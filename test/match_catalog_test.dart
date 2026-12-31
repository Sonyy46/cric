
import 'package:cric_app/core/utils/match_catalog.dart';
import 'package:cric_app/models/match_model.dart';
import 'package:cric_app/models/team_model.dart';
import 'package:cric_app/providers/match_history_provider.dart';
import 'package:cric_app/providers/match_provider.dart';
import 'package:cric_app/providers/preferences_provider.dart';
import 'package:cric_app/repositories/mock_match_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

MatchModel sample(String id, {String seriesId = 'series-one', String seriesName = 'Current matches',
    MatchStatus status = MatchStatus.completed, DateTime? date, DateTime? updatedAt,
    String firstTeam = 'India', String secondTeam = 'Australia'}) =>
  MatchModel(matchId: id, seriesId: seriesId, seriesName: seriesName,
    team1: TeamModel(name: firstTeam, shortName: 'IND'),
    team2: TeamModel(name: secondTeam, shortName: 'AUS'),
    status: status, matchDate: date, updatedAt: updatedAt, matchType: 'ODI');

class TestFeed extends MockMatchRepository {
  TestFeed(this.matches);
  List<MatchModel> matches;
  @override
  Future<List<MatchModel>> getMatches() async => List.of(matches);
  @override
  Stream<List<MatchModel>> watchMatches() async* { yield await getMatches(); }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('tournaments group by real provider ID and never by generic placeholder', () {
    final matches = [
      sample('a', seriesId: 'tour-a'),
      sample('b', seriesId: 'tour-b'),
      sample('c', seriesId: 'tour-a', seriesName: 'India Tour'),
      sample('d', seriesId: 'current-matches'),
      sample('e', seriesId: '', seriesName: 'Named Cup'),
    ];
    final groups = groupSeries(matches);
    expect(groups, hasLength(4));
    final groupA = groups.singleWhere((g) => g.key == 'id:tour-a');
    expect(groupA.title, 'India Tour');
    expect(groupA.matches, hasLength(2));
    final groupB = groups.singleWhere((g) => g.key == 'id:tour-b');
    expect(groupB.providerName, isNull);
    expect(groupB.description, contains('Series name unavailable'));
    expect(groups.last.title, 'Unclassified matches');
  });

  test('team identity uses full names, case and whitespace normalized', () {
    final teams = groupTeams([
      sample('a', firstTeam: 'India Women'),
      sample('b', firstTeam: ' india  women '),
      sample('c', firstTeam: 'India'),
    ]);
    expect(teams.singleWhere((t) => t.key == 'india women').matches, hasLength(2));
    expect(teams.singleWhere((t) => t.key == 'india').matches, hasLength(1));
  });

  test('archive keeps unique completed matches and updates corrected results', () {
    final first = sample('a', date: DateTime(2026, 12, 28));
    final second = sample('b', date: DateTime(2026, 12, 30));
    final latest = second.copyWith(team1Score: '198/5');
    final current = sample('c', status: MatchStatus.live);
    expect(mergeCompletedMatches([first, second], [latest, current]).map((m) => m.matchId), ['b', 'a']);
    expect(mergeCompletedMatches([first, second], [latest], limit: 1).single.team1Score, '198/5');
    expect(mergeCompletedMatches([first], [first.copyWith(status: MatchStatus.live)]), isEmpty);
    expect(mergeCompletedMatches([first], [first.copyWith(status: MatchStatus.stale)]).single.isCompleted, isTrue);
    expect(combineCatalog([first], [first.copyWith(status: MatchStatus.stale)]).single.isCompleted, isTrue);
    expect(combineCatalog([first, second], [second.copyWith(status: MatchStatus.live), current]),
      hasLength(3));
    expect(combineCatalog([first, second], [second.copyWith(status: MatchStatus.live)])
      .singleWhere((m) => m.matchId == 'b').isLive, isTrue);
  });

  test('calendar groups dates locally, preserves undated matches outside cells', () {
    final day = DateTime(2026, 12, 31);
    final matches = [
      sample('a', date: DateTime(2026, 12, 31, 9)),
      sample('b', date: DateTime(2026, 12, 31, 20)),
      sample('c', date: DateTime(2027, 1, 2)),
      sample('undated'),
    ];
    final grouped = matchesByDay(matches);
    expect(grouped.keys, hasLength(2));
    expect(grouped[day]!.map((m) => m.matchId), ['a', 'b']);
    expect(initialCalendarDay(matches, DateTime(2027, 1, 1)), day);
    expect(initialCalendarDay(matches, DateTime(2027, 1, 2)), DateTime(2027, 1, 2));
    expect(initialCalendarDay([], day), day);
  });

  test('completed match history survives restarts and is separate from demo data', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = TestFeed([sample('finished'), sample('future', status: MatchStatus.upcoming)]);
    final first = ProviderContainer(overrides: [
      preferencesProvider.overrideWithValue(prefs),
      isMockDataProvider.overrideWithValue(false),
      matchRepositoryProvider.overrideWithValue(repo),
    ]);
    first.read(matchHistoryProvider);
    await first.read(matchStateProvider.notifier).refresh();
    await Future<void>.delayed(Duration.zero);
    expect(first.read(matchHistoryProvider).map((m) => m.matchId), ['finished']);
    repo.matches = [];
    await first.read(matchStateProvider.notifier).refresh();
    await Future<void>.delayed(Duration.zero);
    expect(first.read(matchCatalogProvider).single.matchId, 'finished');
    first.dispose();

    final second = ProviderContainer(overrides: [
      preferencesProvider.overrideWithValue(prefs),
      isMockDataProvider.overrideWithValue(false),
      matchRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(second.dispose);
    expect(second.read(matchHistoryProvider).single.matchId, 'finished');

    final demo = ProviderContainer(overrides: [
      preferencesProvider.overrideWithValue(prefs),
      isMockDataProvider.overrideWithValue(true),
      matchRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(demo.dispose);
    expect(demo.read(matchHistoryProvider), isEmpty);
  });
}
