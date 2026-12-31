import test from 'node:test';
import assert from 'node:assert/strict';
import { createMatchCache, fetchCurrentMatches, normalizeMatch, safeCricketError } from './cricket-api.mjs';
import { createCricketServer } from './server.mjs';

const fetchedAt = '2026-12-31T06:00:00.000Z';
const sample = {
  id: 'match-demo', matchType: 't20', venue: 'Demo Ground',
  series_id: 'series-demo', seriesName: 'Example Series',
  dateTimeGMT: '2026-12-31T05:00:00',
  teams: ['India', 'Australia'],
  teamInfo: [{ name: 'Australia', shortname: 'AUS' }, { name: 'India', shortname: 'IND' }],
  score: [{ r: 160, w: 4, o: 20, inning: 'India Inning 1' },
    { r: 95, w: 2, o: 12.3, inning: 'Australia Inning 1' }],
  matchStarted: true, matchEnded: false, status: 'Match in progress',
};

test('maps team names, scores, overs, status and GMT time', () => {
  const match = normalizeMatch(sample, fetchedAt);
  assert.equal(match.team1.shortName, 'IND');
  assert.equal(match.team2.shortName, 'AUS');
  assert.equal(match.team1Score, '160/4');
  assert.equal(match.team2Score, '95/2');
  assert.equal(match.team2Overs, '12.3');
  assert.equal(match.status, 'live');
  assert.equal(match.matchDate, '2026-12-31T05:00:00.000Z');
  assert.equal(match.updatedAt, fetchedAt);
  assert.equal(match.recentBalls, undefined);
});

test('handles upcoming, completed and multi-innings matches', () => {
  assert.equal(normalizeMatch({ ...sample, score: [], matchStarted: false }, fetchedAt).status, 'upcoming');
  assert.equal(normalizeMatch({ ...sample, matchEnded: true }, fetchedAt).status, 'completed');
  assert.equal(normalizeMatch({ ...sample, score: [...sample.score,
    { r: 100, w: 1, o: 25, inning: 'India Inning 2' }] }, fetchedAt).team1Score, '100/1');
  assert.equal(normalizeMatch({ ...sample, teams: [] }, fetchedAt), null);
});

test('fetches first page, does not forward credentials or raw provider fields', async () => {
  const snapshot = await fetchCurrentMatches({
    apiKey: 'fake-key',
    now: () => new Date(fetchedAt),
    fetchImpl: async (url) => {
      assert.equal(url.searchParams.get('apikey'), 'fake-key');
      assert.equal(url.searchParams.get('offset'), '0');
      return new Response(JSON.stringify({ apikey: 'fake-key', status: 'success',
        data: [sample], info: { hitsToday: 1, hitsLimit: 100 } }));
    },
  });
  assert.equal(snapshot.data.length, 1);
  assert.equal(snapshot.info.hitsLimit, 100);
  assert.ok(!JSON.stringify(snapshot).includes('fake-key'));
});

test('does not surface raw provider error or request URL', async () => {
  await assert.rejects(fetchCurrentMatches({
    apiKey: 'fake-key',
    fetchImpl: async () => { throw new Error('URL contained fake-key'); },
  }), /^Error: Could not reach CricketData\.$/);
  await assert.rejects(fetchCurrentMatches({
    apiKey: 'fake-key',
    fetchImpl: async () => new Response(JSON.stringify({ status: 'failure', reason: 'fake-key' })),
  }), /did not return a successful match list/);
});

test('coalesces concurrent requests and returns cached scores when refresh fails', async () => {
  let requests = 0;
  let clock = 0;
  let fail = false;
  const get = createMatchCache({ now: () => clock, ttlMs: 100,
    load: async () => {
      requests++;
      if (fail) throw new Error('offline');
      return { data: [], fetchedAt };
    },
  });
  await Promise.all([get(), get()]);
  await get();
  assert.equal(requests, 1);
  clock = 101;
  fail = true;
  assert.equal((await get()).stale, true);
  assert.equal((await get()).stale, true);
  assert.equal(requests, 2);
});

test('proxy serves sanitized matches and rejects non-local browser origins', async (t) => {
  const server = createCricketServer({ load: async () => ({
    data: [normalizeMatch(sample, fetchedAt)], fetchedAt, info: { hitsToday: 2 },
  }) });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const url = `http://127.0.0.1:${server.address().port}/matches`;
  const response = await fetch(url + '?utm_source=chatgpt.com', { headers: { Origin: 'http://localhost:3000' } });
  assert.equal(response.status, 200);
  assert.equal(response.headers.get('access-control-allow-origin'), 'http://localhost:3000');
  const body = await response.json();
  assert.equal(body.data[0].matchId, 'match-demo');
  assert.equal(body.info, undefined);
  assert.equal((await fetch(url)).status, 200);
  assert.equal((await fetch(url.replace('/matches', '/invalid') + '?utm_source=chatgpt.com')).status, 404);
  assert.equal((await fetch(url, { headers: { Origin: 'https://example.com' } })).status, 403);
});

test('safe diagnostics identify network, authentication and quota failures', async () => {
  const failWith = (reason, info) => async () => new Response(JSON.stringify({
    status: 'failure', reason, apikey: 'private-secret', info,
  }));
  const failure = async (fetchImpl) => {
    try {
      await fetchCurrentMatches({ apiKey: 'private-secret', fetchImpl });
      assert.fail('expected error');
    } catch (error) {
      const result = safeCricketError(error);
      assert.ok(!JSON.stringify(result).includes('private-secret'));
      return result;
    }
  };
  assert.equal((await failure(failWith('invalid API key private-secret'))).code, 'INVALID_API_KEY');
  assert.equal((await failure(failWith('quota exceeded', { hitsToday: 100, hitsLimit: 100 }))).code, 'QUOTA_EXCEEDED');
  assert.equal((await failure(async () => { throw new Error('private-secret', { cause: { code: 'ENOTFOUND' } }); })).code, 'NETWORK_ENOTFOUND');
  assert.deepEqual(safeCricketError(new Error('private-secret')), {
    code: 'UNEXPECTED_ERROR', message: 'Unexpected cricket data processing error.',
  });
});
