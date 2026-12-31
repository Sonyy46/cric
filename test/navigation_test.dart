
import 'package:cric_app/models/match_model.dart';
import 'package:cric_app/models/team_model.dart';
import 'package:cric_app/providers/match_provider.dart';
import 'package:cric_app/widgets/match_card.dart';
import 'package:cric_app/repositories/mock_match_repository.dart';
import 'package:cric_app/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _UnverifiedFeed extends MockMatchRepository {
  @override
  Future<List<MatchModel>> getMatches() async => [
    MatchModel(matchId: 'old-odi', seriesId: 'series', seriesName: 'Current matches',
      team1: const TeamModel(name: 'Sri Lanka Women', shortName: 'SLW'),
      team2: const TeamModel(name: 'Australia Women', shortName: 'AUSW'),
      status: MatchStatus.live, matchType: 'ODI', team1Score: '92/5', team1Overs: '21',
      matchDate: DateTime.utc(2026, 12, 15, 4, 30),
      updatedAt: DateTime.utc(2026, 12, 31, 6))
      .withFreshness(DateTime.utc(2026, 12, 31, 6)),
  ];
  @override
  Stream<List<MatchModel>> watchMatches() => Stream.fromFuture(getMatches());
}

void main() {
  testWidgets('unverified innings are not listed as live or completed and expose their last score', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [matchRepositoryProvider.overrideWithValue(_UnverifiedFeed())],
      child: const MaterialApp(home: HomeScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Matches').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Live').first);
    await tester.pumpAndSettle();
    expect(find.text('No confirmed live matches'), findsOneWidget);
    await tester.tap(find.text('View unverified'));
    await tester.pumpAndSettle();
    expect(find.text('UNVERIFIED'), findsWidgets);
    expect(find.text('92/5'), findsWidgets);
    expect(find.text('LIVE'), findsNothing);
    expect(find.text('RESULT'), findsNothing);
    expect(find.text('Last reported score · match status unverified'), findsWidgets);
  });

  testWidgets('bookmarks stay at the right edge across match formats and statuses', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    double? trailingInset;
    for (final status in MatchStatus.values) {
      for (final format in <String?>['T20', 'A long match format label', null]) {
        await tester.pumpWidget(ProviderScope(
          child: MaterialApp(home: Scaffold(body: Padding(
            padding: const EdgeInsets.all(16),
            child: MatchCard(match: MatchModel(
              matchId: 'alignment-test',
              seriesId: 'series',
              seriesName: 'Test series',
              team1: const TeamModel(name: 'India', shortName: 'IND'),
              team2: const TeamModel(name: 'Australia', shortName: 'AUS'),
              status: status,
              matchType: format,
            )),
          ))),
        ));
        await tester.pumpAndSettle();
        final card = tester.getRect(find.byType(MatchCard));
        final bookmark = tester.getRect(find.byTooltip('Save match'));
        final inset = card.right - bookmark.right;
        // The IconButton may add its own inset inside the 12px card padding.
        expect(inset, inInclusiveRange(12, 20));
        expect(inset, closeTo(trailingInset ?? inset, 0.1),
          reason: 'Bookmark alignment must not depend on status or format.');
        trailingInset ??= inset;
      }
    }
  });


  testWidgets('navigate, search, save, open details and clear favourites', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [matchRepositoryProvider.overrideWithValue(MockMatchRepository())],
      child: const MaterialApp(home: HomeScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('CRICKET LIVE'), findsOneWidget);
    expect(find.text('API DATA'), findsNothing);

    await tester.tap(find.text('Matches').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Mumbai Indians');
    await tester.pumpAndSettle();
    expect(find.text('1 match'), findsOneWidget);
    await tester.tap(find.byTooltip('Save match').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('1 saved'), findsOneWidget);
    await tester.tap(find.text('Mumbai Indians').first);
    await tester.pumpAndSettle();
    expect(find.text('Match centre'), findsOneWidget);
    await tester.tap(find.byTooltip('Match actions'));
    await tester.pumpAndSettle();
    expect(find.text('Copy match summary'), findsWidgets);
    await tester.tap(find.text('Match information'));
    await tester.pumpAndSettle();
    expect(find.text('Match information'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove all'));
    await tester.pumpAndSettle();
    expect(find.text('Build your watchlist'), findsOneWidget);
  });
}
