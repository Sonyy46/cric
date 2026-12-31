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
};

void main() {
  test('API stream populates All and each filter through Riverpod', () async {
    var payload = [
      fixtureMatch('live', 'live'),
      fixtureMatch('upcoming', 'upcoming'),
      fixtureMatch('completed', 'completed'),
    ];
    final client = MockClient((_) async => http.Response(
      jsonEncode({'data': payload}), 200,
    ));
    final repo = CricketHttpRepository(
      baseUrl: 'http://localhost:8787',
      client: client,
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
    expect(initial.filteredMatches.length, 3);
    expect(initial.groupedByTournament['API series']!.length, 3);

    final notifier = container.read(matchStateProvider.notifier);
    for (final filter in [MatchFilter.live, MatchFilter.upcoming, MatchFilter.completed]) {
      notifier.setFilter(filter);
      expect(container.read(matchStateProvider).filteredMatches.single.matchId, filter.name);
    }

    notifier.setFilter(MatchFilter.all);
    payload = [fixtureMatch('new', 'live')];
    await notifier.refresh();
    final refreshed = container.read(matchStateProvider);
    expect(refreshed.error, isNull);
    expect(refreshed.filteredMatches.single.matchId, 'new');
  });
}
