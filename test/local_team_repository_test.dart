import 'dart:io';
import 'package:cric_app/features/local_cricket/data/local_team_repository.dart';
import 'package:cric_app/features/local_cricket/models/local_team.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_io.dart';

void main() {
  late Directory directory;
  late LocalTeamRepository repository;
  late String databasePath;
  LocalTeamRepository newRepository() => LocalTeamRepository(
    () => databaseFactoryIo.openDatabase(databasePath),
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('cric_roster_test_');
    databasePath = '${directory.path}/teams.db';
    repository = newRepository();
  });

  tearDown(() async {
    await repository.close();
    await directory.delete(recursive: true);
  });

  test('creates and edits independent teams and persists across reopen', () async {
    final first = await repository.createTeam('  Kangra Kings ', 'kgk');
    final second = await repository.createTeam('Delhi Strikers', 'DS');
    expect(first.shortName, 'KGK');
    await repository.savePlayer(first.id, name: 'Aman', role: PlayerRole.batter, jersey: 7,
      battingStyle: BattingStyle.leftHanded, isCaptain: true);
    await repository.savePlayer(first.id, name: 'Ravi', role: PlayerRole.bowler,
      bowlingStyle: BowlingStyle.rightArmPace);
    await repository.savePlayer(second.id, name: 'Aman', role: PlayerRole.wicketkeeper, jersey: 7);
    await repository.updateTeam(first.id, 'Kangra Royals', 'KGR');
    await repository.close();
    repository = newRepository();
    final teams = await repository.watchTeams().first;
    final kangra = teams.singleWhere((team) => team.id == first.id);
    expect(kangra.name, 'Kangra Royals');
    expect(kangra.shortName, 'KGR');
    expect(kangra.players.length, 2);
    expect(kangra.count(PlayerRole.batter), 1);
    expect(kangra.count(PlayerRole.bowler), 1);
    expect(kangra.count(PlayerRole.wicketkeeper), 0);
    expect(kangra.players.first.battingStyle, BattingStyle.leftHanded);
    expect(teams.singleWhere((team) => team.id == second.id).players.length, 1);
  });

  test('supports role changes, captain transfers and confirmed deletions', () async {
    final team = await repository.createTeam('Local Stars', 'LS');
    await repository.savePlayer(team.id, name: 'Aman', role: PlayerRole.batter, isCaptain: true);
    await repository.savePlayer(team.id, name: 'Ravi', role: PlayerRole.bowler, isCaptain: true);
    var stored = (await repository.watchTeams().first).single;
    expect(stored.players.where((p) => p.isCaptain).single.name, 'Ravi');
    final id = stored.players.first.id;
    await repository.savePlayer(team.id, playerId: id, name: 'Aman Singh',
      role: PlayerRole.allRounder, isCaptain: true);
    stored = (await repository.watchTeams().first).single;
    expect(stored.players.length, 2);
    expect(stored.count(PlayerRole.batter), 0);
    expect(stored.count(PlayerRole.allRounder), 1);
    expect(stored.players.where((p) => p.isCaptain).single.id, id);
    await repository.deletePlayer(team.id, id);
    stored = (await repository.watchTeams().first).single;
    expect(stored.players.single.name, 'Ravi');
    await repository.deleteTeam(team.id);
    expect(await repository.watchTeams().first, isEmpty);
  });

  test('prevents duplicate team names, duplicate players, duplicate jerseys and invalid data', () async {
    final team = await repository.createTeam('Local Stars', 'LS');
    await expectLater(repository.createTeam(' local stars ', 'LST'), throwsA(isA<RosterException>()));
    await expectLater(repository.createTeam('', 'X'), throwsA(isA<RosterException>()));
    await repository.savePlayer(team.id, name: 'Aman', role: PlayerRole.batter, jersey: 9);
    await expectLater(repository.savePlayer(team.id, name: 'aman ', role: PlayerRole.bowler),
      throwsA(isA<RosterException>()));
    await expectLater(repository.savePlayer(team.id, name: 'Ravi', role: PlayerRole.bowler, jersey: 9),
      throwsA(isA<RosterException>()));
    await expectLater(repository.savePlayer(team.id, name: 'Ravi', role: PlayerRole.bowler, jersey: 1000),
      throwsA(isA<RosterException>()));
    expect((await repository.watchTeams().first).single.players.length, 1);
  });
}
