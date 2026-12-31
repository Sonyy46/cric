import 'dart:convert';

import 'package:cric_app/models/match_model.dart';
import 'package:cric_app/repositories/cricket_http_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final fixture = {
    'data': [
      {
        'matchId': 'demo',
        'seriesId': 'series',
        'seriesName': 'Example series',
        'team1': {'name': 'India', 'shortName': 'IND'},
        'team2': {'name': 'Australia', 'shortName': 'AUS'},
        'status': 'live',
        'team1Score': '150/4',
        'team1Overs': '16.2',
        'matchType': 'T20',
        'matchDate': '2026-12-31T05:00:00.000Z',
        'updatedAt': '2026-12-31T06:00:00.000Z',
      },
    ],
  };

  test('reads normalized API data through the proxy', () async {
    final client = MockClient((request) async {
      expect(request.url, Uri.parse('http://localhost:8787/matches'));
      expect(request.url.queryParameters.containsKey('apikey'), isFalse);
      return http.Response(jsonEncode(fixture), 200);
    });
    addTearDown(client.close);
    final repo = CricketHttpRepository(baseUrl: 'http://localhost:8787', client: client,
      now: () => DateTime.utc(2026, 12, 31, 6));
    final matches = await repo.getMatches();
    expect(matches.length, 1);
    expect(matches.single.team1Score, '150/4');
    expect(matches.single.status, MatchStatus.live);
    expect((await repo.getMatchById('demo'))?.team1.shortName, 'IND');
    expect(await repo.getMatchById('missing'), isNull);
    expect((await repo.watchMatches().first).single.matchId, 'demo');
  });

  test('reports a proxy error instead of silently displaying mock scores', () async {
    final client = MockClient((_) async => http.Response('{}', 503));
    addTearDown(client.close);
    final repo = CricketHttpRepository(baseUrl: 'http://localhost:8787', client: client);
    await expectLater(repo.getMatches(), throwsException);
  });

  test('guards outdated, missing-date and failed-refresh live flags from older proxies', () async {
    final match = Map<String, Object?>.from((fixture['data'] as List).single as Map);
    final old = {...match, 'matchId': 'stale', 'matchDate': '2026-12-15T04:30:00Z',
      'matchType': 'ODI', 'team1Score': '92/5'};
    var payload = <String, Object?>{'data': [
      old, {...match, 'matchId': 'missing', 'matchDate': null},
      {...match, 'matchId': 'test', 'matchType': 'Test', 'matchDate': '2026-12-27T05:00:00Z'},
      {...old, 'matchId': 'finished', 'status': 'completed'},
    ]};
    final client = MockClient((_) async => http.Response(jsonEncode(payload), 200));
    addTearDown(client.close);
    final repo = CricketHttpRepository(baseUrl: 'http://localhost:8787', client: client,
      now: () => DateTime.utc(2026, 12, 31, 6));
    final matches = await repo.getMatches();
    expect(matches[0].status, MatchStatus.stale);
    expect(matches[0].statusReason, 'past_expected_duration');
    expect(matches[0].team1Score, '92/5');
    expect(MatchModel.fromJson(matches[0].toJson()).statusReason, 'past_expected_duration');
    expect(matches[1].statusReason, 'missing_start');
    expect(matches[2].isLive, true);
    expect(matches[3].isCompleted, true);

    payload = {'data': [match], 'stale': true};
    expect((await repo.getMatches()).single.statusReason, 'refresh_failed');
    payload = {'data': [{...match, 'updatedAt': '2026-12-31T04:00:00Z'}]};
    expect((await repo.getMatches()).single.statusReason, 'old_snapshot');
  });

  test('rejects a URL with credentials instead of sending them', () async {
    final client = MockClient((_) async {
      fail('Unexpected HTTP request');
    });
    addTearDown(client.close);
    final repo = CricketHttpRepository(baseUrl: 'https://example.test?apikey=secret', client: client);
    await expectLater(repo.getMatches(), throwsFormatException);
  });
}
