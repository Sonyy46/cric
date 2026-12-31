import { createServer } from 'node:http';
import { pathToFileURL } from 'node:url';
import { createMatchCache, fetchCurrentMatches, guardMatchFreshness, safeCricketError } from './cricket-api.mjs';

export function createCricketServer({ load, ttlMs, now = Date.now } = {}) {
  const getMatches = createMatchCache({ load, ttlMs, now });
  return createServer(async (req, res) => {
    // Only local development browser origins are accepted. A production
    // service should use HTTPS and its own configured origin/authorization.
    const origin = req.headers.origin;
    if (origin) {
      let allowed = false;
      try {
        const parsed = new URL(origin);
        allowed = ['http:', 'https:'].includes(parsed.protocol) &&
          ['localhost', '127.0.0.1', '[::1]'].includes(parsed.hostname);
      } catch {}
      if (!allowed) {
        res.writeHead(403).end();
        return;
      }
      res.setHeader('Access-Control-Allow-Origin', origin);
      res.setHeader('Vary', 'Origin');
    }
    res.setHeader('Cache-Control', 'no-store');
    res.setHeader('Content-Type', 'application/json; charset=utf-8');
    const pathname = (req.url ?? '').split('?', 1)[0];
    if (req.method !== 'GET' || pathname !== '/matches') {
      res.writeHead(404).end(JSON.stringify({ error: 'Not found' }));
      return;
    }
    try {
      const snapshot = await getMatches();
      // Do not expose upstream headers, raw response, API quota, or key.
      res.writeHead(200).end(JSON.stringify({
        data: snapshot.data.map((match) => guardMatchFreshness(match, now(), { refreshFailed: snapshot.stale })),
        fetchedAt: snapshot.fetchedAt,
        stale: snapshot.stale,
      }));
    } catch (error) {
      const detail = safeCricketError(error);
      console.warn('Cricket proxy: ' + detail.code + ' — ' + detail.message);
      res.writeHead(503).end(JSON.stringify({
        error: 'Cricket data unavailable.',
        code: detail.code,
        reason: detail.message,
      }));
    }
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const apiKey = process.env.API_CRIC_CRED;
  if (!apiKey?.trim()) {
    console.error('Set the API_CRIC_CRED environment variable before starting the server.');
    process.exitCode = 1;
  } else {
    const port = Number(process.env.PORT || 8787);
    const server = createCricketServer({ load: async () => {
      const snapshot = await fetchCurrentMatches({ apiKey });
      console.log('Fetched ' + snapshot.data.length + ' matches from CricketData.');
      return snapshot;
    } });
    // Bind loopback only. Android emulator's 10.0.2.2 provides host access.
    server.listen(port, '127.0.0.1', () => {
      console.log(`Cricket proxy running at http://127.0.0.1:${port}/matches`);
    });
  }
}
