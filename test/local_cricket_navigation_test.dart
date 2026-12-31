import 'dart:async';
import 'package:cric_app/features/local_cricket/data/local_team_repository.dart';
import 'package:cric_app/features/local_cricket/models/local_team.dart';
import 'package:cric_app/features/local_cricket/providers/local_team_provider.dart';
import 'package:cric_app/features/local_cricket/providers/firebase_roster_provider.dart';
import 'package:cric_app/features/local_cricket/screens/local_cricket_screen.dart';
import 'package:cric_app/providers/match_provider.dart';
import 'package:cric_app/repositories/mock_match_repository.dart';
import 'package:cric_app/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';


void main() {
  testWidgets('home opens local cricket; create team and add, filter, remove a player', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _MemoryRoster();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        matchRepositoryProvider.overrideWithValue(MockMatchRepository()),
        localTeamRepositoryProvider.overrideWithValue(repo),
        firebaseConfigurationAvailableProvider.overrideWithValue(false),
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
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    unawaited(repo.close());
  });
}

 // The database itself is tested on disk in local_team_repository_test.dart.
 // Use a deterministic stream for widget tests, avoiding IO in Flutter's fake clock.
class _MemoryRoster extends LocalTeamRepository {
  _MemoryRoster() : super(() => throw UnimplementedError());
  List<LocalTeam> _teams = [];
  final _updates = StreamController<List<LocalTeam>>.broadcast();

  void _emit() => _updates.add(List.unmodifiable(_teams));

  @override
  Stream<List<LocalTeam>> watchTeams() async* {
    yield List.unmodifiable(_teams);
    yield* _updates.stream;
  }

  @override
  Future<LocalTeam> createTeam(String name, String shortName) async {
    final team = LocalTeam(id: 'team', name: name, shortName: shortName);
    _teams = [..._teams, team];
    _emit();
    return team;
  }

  @override
  Future<void> savePlayer(String teamId, {
    String? playerId, required String name, required PlayerRole role, int? jersey,
    BattingStyle battingStyle = BattingStyle.unspecified,
    BowlingStyle bowlingStyle = BowlingStyle.unspecified, bool isCaptain = false,
  }) async {
    final player = LocalPlayer(id: playerId ?? 'player', name: name, role: role,
      jersey: jersey, battingStyle: battingStyle, bowlingStyle: bowlingStyle, isCaptain: isCaptain);
    _teams = [for (final team in _teams)
      if (team.id == teamId) team.withPlayers([...team.players, player]) else team];
    _emit();
  }

  @override
  Future<void> deletePlayer(String teamId, String playerId) async {
    _teams = [for (final team in _teams)
      if (team.id == teamId) team.withPlayers(team.players.where((p) => p.id != playerId)) else team];
    _emit();
  }

  @override
  Future<void> close() => _updates.close();
}
