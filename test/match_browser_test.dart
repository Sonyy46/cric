
import 'package:cric_app/core/utils/match_browser.dart';
import 'package:cric_app/models/match_model.dart';
import 'package:cric_app/models/team_model.dart';
import 'package:cric_app/providers/match_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  MatchModel match(String id, MatchStatus status, String format, DateTime? date) =>
    MatchModel(matchId: id, seriesId: 'series', seriesName: 'International cup',
      team1: const TeamModel(name: 'India', shortName: 'IND'),
      team2: const TeamModel(name: 'Australia', shortName: 'AUS'),
      matchType: format, venue: 'Delhi', status: status, matchDate: date);

  final matches = [
    match('live', MatchStatus.live, 'T20', DateTime(2026, 12, 31)),
    match('past', MatchStatus.completed, 'ODI', DateTime(2026, 12, 28)),
    match('future', MatchStatus.upcoming, 'T20', DateTime(2027, 1, 2)),
    match('unknown', MatchStatus.upcoming, 'T20', null),
  ];

  test('status, format and case-insensitive search combine', () {
    const filter = MatchBrowserFilter(status: MatchFilter.upcoming, format: 'T20');
    expect(filter.apply(matches, query: 'aus').map((m) => m.matchId), ['future', 'unknown']);
    expect(filter.apply(matches, query: 'not found'), isEmpty);
    expect(filter.apply(matches, query: 'delhi'), hasLength(2));
    expect(availableFormats(matches), ['ODI', 'T20']);
  });

  test('sorts dates and keeps matches without dates last', () {
    expect(const MatchBrowserFilter(sort: MatchSort.newest).apply(matches).map((m) => m.matchId),
      ['future', 'live', 'past', 'unknown']);
    expect(const MatchBrowserFilter(sort: MatchSort.earliest).apply(matches).map((m) => m.matchId),
      ['past', 'live', 'future', 'unknown']);
  });
}
