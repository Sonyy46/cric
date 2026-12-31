
import 'package:cric_app/providers/match_provider.dart';
import 'package:cric_app/repositories/mock_match_repository.dart';
import 'package:cric_app/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  testWidgets('open a team profile, tournament and match calendar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [matchRepositoryProvider.overrideWithValue(MockMatchRepository())],
      child: const MaterialApp(home: HomeScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'India');
    await tester.pumpAndSettle();
    await tester.tap(find.text('India').first);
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
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Match calendar'));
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
