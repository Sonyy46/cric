import 'package:cric_app/features/local_cricket/data/local_team_repository.dart';
import 'package:cric_app/features/local_cricket/models/local_team.dart';
import 'package:cric_app/features/local_cricket/providers/local_team_provider.dart';
import 'package:cric_app/features/local_cricket/screens/local_cricket_screen.dart';
import 'package:cric_app/providers/match_provider.dart';
import 'package:cric_app/repositories/mock_match_repository.dart';
import 'package:cric_app/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  testWidgets('home opens local cricket; create team and add, filter, remove a player', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final factory = newDatabaseFactoryMemory();
    final repo = LocalTeamRepository(() => factory.openDatabase('roster_ui'));
    addTearDown(repo.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        matchRepositoryProvider.overrideWithValue(MockMatchRepository()),
        localTeamRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaterialApp(home: HomeScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Local cricket'));
    await tester.pumpAndSettle();
    expect(find.byType(LocalCricketScreen), findsOneWidget);
    expect(find.text('Build your first team'), findsOneWidget);
    await tester.tap(find.text('Create team'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Kangra Kings');
    await tester.enterText(find.byType(TextFormField).at(1), 'KGK');
    await tester.tap(find.text('Save team'));
    await tester.pumpAndSettle();
    expect(find.byType(LocalTeamScreen), findsOneWidget);
    expect(find.text('Kangra Kings'), findsOneWidget);
    await tester.tap(find.text('Add player'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Aman');
    await tester.enterText(find.byType(TextFormField).at(1), '7');
    await tester.tap(find.byType(DropdownButtonFormField<PlayerRole>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bowler').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save player'));
    await tester.tap(find.text('Save player'));
    await tester.pumpAndSettle();
    expect(find.text('Aman'), findsOneWidget);
    expect(find.text('1 squad member'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Batters'));
    await tester.pumpAndSettle();
    expect(find.text('No players in this role'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Player actions: Aman'));
    await tester.tap(find.byTooltip('Player actions: Aman'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove player'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Aman'), findsOneWidget);
    await tester.tap(find.byTooltip('Player actions: Aman'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove player'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No players yet'), findsOneWidget);
  });
}
