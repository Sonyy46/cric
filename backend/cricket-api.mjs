const ENDPOINT = 'https://api.cricapi.com/v1/currentMatches';
export const CACHE_MS = 20 * 60 * 1000;

class CricketApiError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

// Only expose messages created by this module; never leak request URLs,
// raw provider error bodies or nested exceptions that could contain a key.
export function safeCricketError(error) {
  if (error instanceof CricketApiError) {
    return { code: error.code, message: error.message };
  }
  return { code: 'UNEXPECTED_ERROR', message: 'Unexpected cricket data processing error.' };
}

const NETWORK_CODES = new Set([
  'ENOTFOUND', 'EAI_AGAIN', 'ECONNREFUSED', 'ECONNRESET', 'ETIMEDOUT',
  'UND_ERR_CONNECT_TIMEOUT', 'UND_ERR_SOCKET', 'UND_ERR_HEADERS_TIMEOUT',
  'SELF_SIGNED_CERT_IN_CHAIN', 'DEPTH_ZERO_SELF_SIGNED_CERT',
  'UNABLE_TO_VERIFY_LEAF_SIGNATURE', 'UNABLE_TO_GET_ISSUER_CERT_LOCALLY',
  'CERT_HAS_EXPIRED', 'ERR_TLS_CERT_ALTNAME_INVALID',
]);

function networkError(error) {
  const candidates = [error?.cause?.code, error?.code,
    ...(Array.isArray(error?.cause?.errors) ? error.cause.errors.map((item) => item?.code) : [])];
  const code = candidates.find((item) => NETWORK_CODES.has(item));
  if (error?.name === 'TimeoutError' || error?.name === 'AbortError') {
    return new CricketApiError('NETWORK_TIMEOUT', 'CricketData request timed out. Check the internet connection.');
  }
  return new CricketApiError(code ? 'NETWORK_' + code : 'NETWORK_ERROR',
    code ? 'Could not reach CricketData (' + code + ').' : 'Could not reach CricketData.');
}

const string = (value) => typeof value === 'string' ? value.trim() : '';
const nameKey = (value) => string(value).toLowerCase().replace(/\s+/g, ' ');

function normalizeTeam(name, teamInfo) {
  const info = teamInfo.find((item) => nameKey(item?.name) === nameKey(name));
  const words = name.split(/\s+/);
  const abbreviation = words.length === 1 ? name.slice(0, 3) :
    words.map((word) => word[0]).join('').slice(0, 3);
  return {
    name,
    shortName: string(info?.shortname) || string(info?.shortName) ||
      abbreviation.toUpperCase(),
  };
}

function statusOf(match, scores) {
  const note = string(match.status);
  if (match.matchEnded === true ||
      /\b(won by|won the match|match tied|no result|abandoned|cancelled|canceled|drawn|match over|match completed|match ended)\b/i.test(note)) {
    return 'completed';
  }
  if (match.matchStarted === false || /\b(not started|scheduled|starts at|starts on|yet to start)\b/i.test(note)) {
    return 'upcoming';
  }
  if (match.matchStarted === true || scores.length > 0 ||
      /\b(in progress|innings break|live|stumps|lunch|tea break)\b/i.test(note)) {
    return 'live';
  }
  return 'upcoming';
}

function scoreFor(team, scores) {
  // CricAPI's score list includes the side and innings in the "inning" field.
  // For multi-innings matches, display the latest reported innings of each team.
  const keys = [nameKey(team.name), nameKey(team.shortName)].filter(Boolean);
  const entries = scores.filter((entry) => {
    const inning = nameKey(entry?.inning);
    return keys.some((key) => inning === key ||
      inning.startsWith(key + ' inning') || inning.startsWith(key + ' innings'));
  });
  const score = entries.at(-1);
  if (!score) return {};
  const runs = score.r;
  const wickets = score.w;
  return {
    score: Number.isFinite(runs) && Number.isFinite(wickets) ? `${runs}/${wickets}` : undefined,
    overs: Number.isFinite(score.o) || (typeof score.o === 'string' && /^\d+(\.\d+)?$/.test(score.o))
      ? String(score.o) : undefined,
  };
}

function gmtDate(value) {
  const raw = string(value);
  if (!raw) return undefined;
  const withZone = /(?:Z|[+-]\d\d:\d\d|[+-]\d{4})$/i.test(raw) ? raw : raw + 'Z';
  const date = new Date(withZone);
  return Number.isNaN(date.valueOf()) ? undefined : date.toISOString();
}

const HOUR_MS = 60 * 60 * 1000;

// Conservative upper bounds from scheduled start, not guessed final scores.
// Unknown and multi-day formats get six days of grace.
export function matchDurationLimitMs(matchType) {
  const type = string(matchType).toUpperCase().replace(/[\s_-]+/g, '');
  if (/^(T10|T20|T20I|IT20|T100|HUNDRED|THEHUNDRED)$/.test(type)) return 12 * HOUR_MS;
  if (/^(ODI|OD|ONEDAY|LISTA|50OVER)$/.test(type)) return 24 * HOUR_MS;
  return 6 * 24 * HOUR_MS;
}

export const MAX_LIVE_SNAPSHOT_AGE_MS = 60 * 60 * 1000;

// A fetch timestamp says when we checked the provider, not when play happened.
// Apply this to freshly mapped records AND cached responses as time moves on.
export function guardMatchFreshness(match, checkedAt, { refreshFailed = false } = {}) {
  if (!['live', 'upcoming'].includes(match.status)) return match;
  const now = new Date(checkedAt).valueOf();
  const start = Date.parse(match.matchDate ?? '');
  const fetched = Date.parse(match.updatedAt ?? '');
  if (!Number.isFinite(now)) return match;
  let reason;
  if (Number.isFinite(start) && now - start >= matchDurationLimitMs(match.matchType)) {
    reason = 'past_expected_duration';
  } else if (match.status === 'live') {
    if (!Number.isFinite(start)) reason = 'missing_start';
    else if (start > now + 30 * 60 * 1000) reason = 'future_start';
    else if (refreshFailed) reason = 'refresh_failed';
    else if (!Number.isFinite(fetched) || now - fetched >= MAX_LIVE_SNAPSHOT_AGE_MS) reason = 'old_snapshot';
  }
  return reason ? { ...match, status: 'stale', statusReason: reason } : match;
}

export function normalizeMatch(match, fetchedAt) {
  if (!match || typeof match !== 'object') return null;
  const id = string(match.id);
  const teamInfo = Array.isArray(match.teamInfo) ? match.teamInfo : [];
  const teams = (Array.isArray(match.teams) ? match.teams : teamInfo.map((t) => t?.name))
    .map(string).filter(Boolean);
  if (!id || teams.length < 2) return null;
  const team1 = normalizeTeam(teams[0], teamInfo);
  const team2 = normalizeTeam(teams[1], teamInfo);
  const scores = Array.isArray(match.score) ? match.score : [];
  const score1 = scoreFor(team1, scores);
  const score2 = scoreFor(team2, scores);
  return guardMatchFreshness({
    matchId: id,
    seriesId: string(match.series_id) || string(match.seriesId) || 'current-matches',
    // The currentMatches feed often has only a series ID. Never use a match
    // title as a fake tournament name or spend extra calls per match.
    seriesName: string(match.seriesName) || string(match.series) || 'Current matches',
    team1,
    team2,
    status: statusOf(match, scores),
    team1Score: score1.score,
    team1Overs: score1.overs,
    team2Score: score2.score,
    team2Overs: score2.overs,
    statusNote: string(match.status) || undefined,
    venue: string(match.venue) || undefined,
    matchDate: gmtDate(match.dateTimeGMT),
    updatedAt: fetchedAt,
    matchType: string(match.matchType).toUpperCase() || undefined,
    // Batting side, target and recent balls are not provided reliably by
    // this endpoint. The UI omits them rather than inventing them.
  }, fetchedAt);
}

export async function fetchCurrentMatches({
  apiKey,
  fetchImpl = fetch,
  now = () => new Date(),
} = {}) {
  if (typeof apiKey !== 'string' || !apiKey.trim()) {
    throw new CricketApiError('MISSING_API_KEY', 'API_CRIC_CRED is not configured.');
  }
  const url = new URL(ENDPOINT);
  url.searchParams.set('apikey', apiKey.trim());
  url.searchParams.set('offset', '0');
  let response;
  try {
    response = await fetchImpl(url, {
      headers: { Accept: 'application/json' },
      signal: AbortSignal.timeout(15000),
      redirect: 'error',
    });
  } catch (error) {
    throw networkError(error);
  }
  if (!response.ok) {
    if (response.status === 429) {
      throw new CricketApiError('QUOTA_EXCEEDED', 'CricketData returned HTTP 429. Check your API quota.');
    }
    if ([401, 403].includes(response.status)) {
      throw new CricketApiError('AUTH_OR_ACCESS_DENIED', 'CricketData denied access (HTTP ' + response.status + '). Check your API key and network.');
    }
    throw new CricketApiError('UPSTREAM_HTTP_ERROR', 'CricketData HTTP status ' + response.status + '.');
  }
  let payload;
  try {
    payload = await response.json();
  } catch {
    throw new CricketApiError('INVALID_JSON', 'CricketData returned invalid JSON.');
  }
  if (payload?.status !== 'success' || !Array.isArray(payload.data)) {
    const reason = [payload?.reason, payload?.message, payload?.error].map(string).join(' ');
    const used = payload?.info?.hitsToday;
    const limit = payload?.info?.hitsLimit;
    if ((Number.isInteger(used) && Number.isInteger(limit) && limit > 0 && used >= limit) ||
        /quota|limit exceeded|hits? limit|too many requests/i.test(reason)) {
      throw new CricketApiError('QUOTA_EXCEEDED', 'CricketData daily request quota is exhausted.');
    }
    if (/invalid.*(?:api.?key|key)|api.?key.*(?:invalid|missing|incorrect)|unauthori[sz]ed/i.test(reason)) {
      throw new CricketApiError('INVALID_API_KEY', 'CricketData rejected the API key. Re-enter the key from your dashboard.');
    }
    throw new CricketApiError('PROVIDER_REJECTED', 'CricketData did not return a successful match list. Check your key and quota.');
  }
  const fetchedAt = now().toISOString();
  const matches = payload.data.map((match) => normalizeMatch(match, fetchedAt)).filter(Boolean);
  if (payload.data.length > 0 && matches.length === 0) {
    throw new CricketApiError('INVALID_MATCH_FORMAT', 'CricketData returned matches in an unexpected format.');
  }
  const safeInteger = (value) => Number.isInteger(value) ? value : null;
  return {
    data: matches,
    fetchedAt,
    info: {
      hitsToday: safeInteger(payload.info?.hitsToday),
      hitsLimit: safeInteger(payload.info?.hitsLimit),
      totalRows: safeInteger(payload.info?.totalRows),
    },
  };
}

export function createMatchCache({ load, ttlMs = CACHE_MS, now = Date.now }) {
  let cached;
  let latestAttempt = -Infinity;
  let lastError;
  let inFlight;
  return async function getMatches() {
    if (inFlight) return inFlight;
    if (now() - latestAttempt < ttlMs) {
      if (cached) return cached;
      if (lastError) throw lastError;
    }
    latestAttempt = now();
    inFlight = (async () => {
      try {
        cached = { ...await Promise.resolve().then(load), stale: false };
        lastError = undefined;
        return cached;
      } catch (error) {
        lastError = error;
        if (cached) {
          cached = { ...cached, stale: true };
          return cached;
        }
        // Avoid retrying the external API repeatedly if the key or quota fails.
        // Do not cache exceptions forever: a later request can retry.
        throw error;
      } finally {
        inFlight = undefined;
      }
    })();
    return inFlight;
  };
}
