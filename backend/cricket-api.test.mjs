import test from 'node:test';
import assert from 'node:assert/strict';
import { createMatchCache, fetchCurrentMatches, normalizeMatch, guardMatchFreshness, safeCricketError } from './cricket-api.mjs';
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
  const server = createCricketServer({ now: () => Date.parse(fetchedAt), load: async () => ({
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

test('overdue ODI with an old innings snapshot becomes unverified, never a fabricated result', () => {
  const match = normalizeMatch({
    ...sample,
    matchType: 'odi',
    dateTimeGMT: '2026-12-15T04:30:00',
    teams: ['Sri Lanka Women', 'Australia Women'],
    score: [{ r: 92, w: 5, o: 21, inning: 'Sri Lanka Women Inning 1' }],
    status: 'Match reduced to 45 overs due to rain - Australia Women opt to bowl',
  }, fetchedAt);
  assert.equal(match.status, 'stale');
  assert.equal(match.statusReason, 'past_expected_duration');
  assert.equal(match.team1Score, '92/5');
  assert.equal(match.team2Score, undefined);
  assert.equal(match.updatedAt, fetchedAt);
});

test('fresh limited overs and multi-day tests remain live; expired fixtures are unverified', () => {
  const earlier = '2026-12-27T05:00:00';
  assert.equal(normalizeMatch({ ...sample, matchType: 'test', dateTimeGMT: earlier }, fetchedAt).status, 'live');
  assert.equal(normalizeMatch({ ...sample, matchType: 'odi', dateTimeGMT: earlier }, fetchedAt).status, 'stale');
  assert.equal(normalizeMatch({ ...sample, matchType: 't20', dateTimeGMT: '2026-12-30T16:00:00' }, fetchedAt).status, 'stale');
  assert.equal(normalizeMatch({ ...sample, dateTimeGMT: earlier, matchStarted: false, score: [], status: 'Scheduled' }, fetchedAt).status, 'stale');
  assert.equal(normalizeMatch({ ...sample, dateTimeGMT: '2027-01-01T05:00:00', matchStarted: false, score: [], status: 'Scheduled' }, fetchedAt).status, 'upcoming');
  assert.equal(normalizeMatch({ ...sample, dateTimeGMT: undefined }, fetchedAt).statusReason, 'missing_start');
  assert.equal(normalizeMatch({ ...sample, dateTimeGMT: '2027-01-01T05:00:00' }, fetchedAt).statusReason, 'future_start');
});

test('confirmed result takes priority even if old, but winning a toss is not a match result', () => {
  assert.equal(normalizeMatch({ ...sample, dateTimeGMT: '2026-12-15T04:30:00',
    status: 'Australia won by 5 wickets', matchEnded: false }, fetchedAt).status, 'completed');
  assert.equal(normalizeMatch({ ...sample, status: 'Australia won the toss and elected to bowl' }, fetchedAt).status, 'live');
  assert.equal(guardMatchFreshness({ ...normalizeMatch(sample, fetchedAt), status: 'completed' }, fetchedAt, { refreshFailed: true }).status, 'completed');
});

test('proxy re-evaluates cached live status and does not spend another request', async (t) => {
  let requests = 0;
  let clock = Date.parse(fetchedAt);
  const server = createCricketServer({ now: () => clock, ttlMs: 2 * 60 * 60 * 1000, load: async () => {
    requests++;
    return { data: [normalizeMatch(sample, fetchedAt)], fetchedAt };
  } });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const url = `http://127.0.0.1:${server.address().port}/matches`;
  assert.equal((await (await fetch(url)).json()).data[0].status, 'live');
  clock += 60 * 60 * 1000;
  const expired = (await (await fetch(url)).json()).data[0];
  assert.equal(expired.status, 'stale');
  assert.equal(expired.statusReason, 'old_snapshot');
  assert.equal(requests, 1);
});

test('failed upstream refresh demotes cached live status without changing confirmed results', async (t) => {
  let fail = false;
  let clock = Date.parse(fetchedAt);
  const server = createCricketServer({ now: () => clock, ttlMs: 100, load: async () => {
    if (fail) throw new Error('offline');
    return { data: [normalizeMatch(sample, fetchedAt), normalizeMatch({ ...sample, id: 'result', matchEnded: true }, fetchedAt)], fetchedAt };
  } });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const url = `http://127.0.0.1:${server.address().port}/matches`;
  await fetch(url);
  fail = true;
  clock += 101;
  const cached = await (await fetch(url)).json();
  assert.equal(cached.stale, true);
  assert.equal(cached.data[0].statusReason, 'refresh_failed');
  assert.equal(cached.data[1].status, 'completed');
});
