
import 'package:cric_app/providers/match_provider.dart';
import 'package:cric_app/repositories/mock_match_repository.dart';
import 'package:cric_app/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
