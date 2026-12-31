
import 'package:cric_app/providers/match_provider.dart';
import 'package:cric_app/repositories/mock_match_repository.dart';
import 'package:cric_app/screens/home/home_screen.dart';
import 'package:cric_app/screens/explore/explore_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  testWidgets('Explore switches categories and opens tournament and format results', (tester) async {
    await tester.binding.setSurfaceSize(const Size(340, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [matchRepositoryProvider.overrideWithValue(MockMatchRepository())],
      child: const MaterialApp(home: HomeScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore').hitTestable());
    await tester.pumpAndSettle();

    final search = find.byKey(const ValueKey('explore-search'));
    await tester.enterText(search, 'India');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'India').hitTestable(), findsOneWidget);

    // Test the category button itself, not only a link from a team profile.
    await tester.tap(find.byKey(const ValueKey('explore-category-series')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, isEmpty);
    expect(tester.widget<TextField>(search).decoration!.hintText, 'Search tournaments');
    expect(find.byKey(const ValueKey('explore-count-series')), findsOneWidget);
    final asiaCup = find.widgetWithText(ListTile, 'Asia Cup 2026 [MOCK DEMO]').hitTestable();
    expect(asiaCup, findsOneWidget);
    await tester.tap(asiaCup);
    await tester.pumpAndSettle();
    expect(find.text('Tournament matches'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('explore-category-formats')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).decoration!.hintText, 'Search formats');
    expect(find.byKey(const ValueKey('explore-count-formats')), findsOneWidget);
    final t20 = find.widgetWithText(ListTile, 'T20').hitTestable();
    expect(t20, findsOneWidget);
    await tester.tap(t20);
    await tester.pumpAndSettle();
    expect(find.text('T20 matches'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('explore-category-teams')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).decoration!.hintText, 'Search teams');
    expect(find.byKey(const ValueKey('explore-count-teams')), findsOneWidget);
  });


  testWidgets('open a team profile, tournament and match calendar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [matchRepositoryProvider.overrideWithValue(MockMatchRepository())],
      child: const MaterialApp(home: HomeScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explore').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Discover cricket').hitTestable(), findsOneWidget);
    final search = find.descendant(of: find.byType(ExploreScreen), matching: find.byType(TextField));
    await tester.enterText(search, 'India');
    await tester.pumpAndSettle();
    final india = find.widgetWithText(ListTile, 'India').hitTestable();
    expect(india, findsOneWidget);
    await tester.tap(india);
    await tester.pumpAndSettle();
    expect(find.text('Team profile'), findsOneWidget);
    expect(find.text('Match history'), findsOneWidget);
    final tournament = find.widgetWithText(ActionChip, 'Asia Cup 2026 [MOCK DEMO]');
    await tester.ensureVisible(tournament);
    await tester.tap(tournament);
    await tester.pumpAndSettle();
    expect(find.text('Tournament'), findsOneWidget);
    expect(find.text('Tournament matches'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Match calendar').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Match calendar'), findsOneWidget);
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    final today = DateTime.now();
    final currentMonth = DateFormat('MMMM yyyy').format(today);
    expect(find.text(currentMonth), findsOneWidget);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text(DateFormat('MMMM yyyy').format(DateTime(today.year, today.month + 1))), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text(currentMonth), findsOneWidget);
    final key = ValueKey('calendar-day-${DateFormat('yyyy-MM-dd').format(today)}');
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
    expect(find.text(DateFormat('EEE, d MMM yyyy').format(today)), findsOneWidget);
  });
}
