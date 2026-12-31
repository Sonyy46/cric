import 'dart:async';
import 'dart:convert';

import 'package:cric_app/providers/match_provider.dart';
import 'package:cric_app/repositories/cricket_http_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> fixtureMatch(String id, String status) => {
  'matchId': id,
  'seriesId': 'series-id',
  'seriesName': 'API series',
  'team1': {'name': 'India', 'shortName': 'IND'},
  'team2': {'name': 'Australia', 'shortName': 'AUS'},
  'status': status,
  'matchType': 'ODI',
  'matchDate': status == 'live' ? '2026-12-31T05:00:00Z' : status == 'upcoming' ? '2027-01-01T05:00:00Z' : '2026-12-15T05:00:00Z',
  'updatedAt': '2026-12-31T06:00:00Z',
};

void main() {
  test('API stream populates All and each filter through Riverpod', () async {
    var fail = false;
    var payload = [
      fixtureMatch('live', 'live'),
      fixtureMatch('upcoming', 'upcoming'),
      fixtureMatch('completed', 'completed'),
      {...fixtureMatch('stale', 'live'), 'matchDate': '2026-12-15T04:30:00Z'},
    ];
    final client = MockClient((_) async => http.Response(
      fail ? '{}' : jsonEncode({'data': payload}), fail ? 503 : 200,
    ));
    final repo = CricketHttpRepository(
      baseUrl: 'http://localhost:8787',
      client: client,
      now: () => DateTime.utc(2026, 12, 31, 6),
    );
    final container = ProviderContainer(overrides: [
      cricketProxyUrlProvider.overrideWithValue('http://localhost:8787'),
      matchRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(client.close);
    addTearDown(container.dispose);

    final loaded = Completer<MatchState>();
    final sub = container.listen(matchStateProvider, (_, next) {
      if (!next.isLoading && !loaded.isCompleted) loaded.complete(next);
    }, fireImmediately: true);
    addTearDown(sub.close);

    final initial = await loaded.future.timeout(const Duration(seconds: 5));
    expect(initial.error, isNull);
    expect(initial.filteredMatches.length, 4);
    expect(initial.groupedByTournament['API series']!.length, 4);

    final notifier = container.read(matchStateProvider.notifier);
    for (final filter in [MatchFilter.live, MatchFilter.upcoming, MatchFilter.completed, MatchFilter.stale]) {
      notifier.setFilter(filter);
      expect(container.read(matchStateProvider).filteredMatches.single.matchId, filter.name);
    }

    notifier.setFilter(MatchFilter.all);
    payload = [fixtureMatch('new', 'live')];
    await notifier.refresh();
    final refreshed = container.read(matchStateProvider);
    expect(refreshed.error, isNull);
    expect(refreshed.filteredMatches.single.matchId, 'new');
    expect(refreshed.filteredMatches.single.isLive, true);
    fail = true;
    await notifier.refresh();
    expect(container.read(matchStateProvider).matches.single.isStale, true);
    expect(container.read(matchStateProvider).matches.single.statusReason, 'refresh_failed');
    notifier.setFilter(MatchFilter.live);
    expect(container.read(matchStateProvider).filteredMatches, isEmpty);
    fail = false;
    await notifier.refresh();
    expect(container.read(matchStateProvider).filteredMatches.single.isLive, true);
  });
}
