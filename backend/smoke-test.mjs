import { fetchCurrentMatches, safeCricketError } from './cricket-api.mjs';

try {
  const snapshot = await fetchCurrentMatches({ apiKey: process.env.API_CRIC_CRED });
  console.log('CricketData API authentication and response mapping succeeded.');
  console.log(`Normalized matches: ${snapshot.data.length}`);
  console.log(`API requests used: ${snapshot.info.hitsToday ?? 'unknown'} / ${snapshot.info.hitsLimit ?? 'unknown'}`);
  if (snapshot.info.totalRows !== null && snapshot.info.totalRows > snapshot.data.length) {
    console.log('Only the first API page was requested to conserve quota.');
  }
} catch (error) {
  const detail = safeCricketError(error);
  console.error(detail.code + ' — ' + detail.message);
  process.exitCode = 1;
}
