import 'package:cric_app/features/local_cricket/data/firestore_team_repository.dart';
import 'package:cric_app/features/local_cricket/models/local_team.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreTeamRepository first;
  late FirestoreTeamRepository second;

  setUp(() {
    db = FakeFirebaseFirestore();
    first = FirestoreTeamRepository(db, 'owner-a');
    second = FirestoreTeamRepository(db, 'owner-b');
  });

  test('private paths, normalized codes and cross-device roster changes', () async {
    final team = await first.createTeam(' Kangra Kings ', 'kgk');
    final other = FirestoreTeamRepository(db, 'owner-a');
    await other.savePlayer(team.id, name: 'Aman', role: PlayerRole.batter, jersey: 7,
      isCaptain: true);
    final roster = (await first.watchTeams().first).single;
    expect(roster.name, 'Kangra Kings');
    expect(roster.shortName, 'KGK');
    expect(roster.players.single.name, 'Aman');
    expect(await second.watchTeams().first, isEmpty);
    expect((await db.doc('users/owner-a/teams/${team.id}').get()).exists, true);
    await second.createTeam('Kangra Kings', 'KGK');
    expect((await second.watchTeams().first).length, 1);
  });

  test('name reservations prevent duplicates and are released by rename and delete', () async {
    final team = await first.createTeam('Kangra Kings', 'KGK');
    await expectLater(first.createTeam(' kangra kings ', 'KG'), throwsA(isA<RosterException>()));
    final other = await first.createTeam('Delhi', 'DEL');
    await expectLater(first.updateTeam(team.id, 'Delhi', 'DEL'), throwsA(isA<RosterException>()));
    await first.updateTeam(team.id, 'Kangra Royals', 'KGR');
    await first.createTeam('Kangra Kings', 'KGK');
    await first.deleteTeam(other.id);
    await first.createTeam('Delhi', 'DEL');
    expect((await first.watchTeams().first).length, 3);
  });

  test('captain transfers, duplicate players and jersey numbers and remove player', () async {
    final team = await first.createTeam('Local Stars', 'LS');
    await first.savePlayer(team.id, name: 'Aman', role: PlayerRole.batter, jersey: 7, isCaptain: true);
    await expectLater(first.savePlayer(team.id, name: 'aman', role: PlayerRole.bowler),
      throwsA(isA<RosterException>()));
    await expectLater(first.savePlayer(team.id, name: 'Ravi', role: PlayerRole.bowler, jersey: 7),
      throwsA(isA<RosterException>()));
    await first.savePlayer(team.id, name: 'Ravi', role: PlayerRole.bowler, jersey: 8, isCaptain: true);
    var roster = (await first.watchTeams().first).single;
    expect(roster.players.where((p) => p.isCaptain).single.name, 'Ravi');
    final player = roster.players.first;
    await first.savePlayer(team.id, playerId: player.id, name: 'Aman Singh',
      role: PlayerRole.allRounder, jersey: 7);
    roster = (await first.watchTeams().first).single;
    expect(roster.count(PlayerRole.allRounder), 1);
    await first.deletePlayer(team.id, player.id);
    expect((await first.watchTeams().first).single.players.single.name, 'Ravi');
  });

  test('device copy retains stable IDs and refuses to overwrite cloud or duplicate names', () async {
    final team = LocalTeam(id: 'device-team', name: 'Kangra Kings', shortName: 'KGK', players: [
      const LocalPlayer(id: 'p1', name: 'Aman', role: PlayerRole.wicketkeeper, isCaptain: true),
    ]);
    expect(await first.importTeam(team), TeamImportResult.imported);
    expect(await first.importTeam(team), TeamImportResult.alreadyExists);
    await first.updateTeam(team.id, 'Kangra Royals', 'KGR');
    expect(await first.importTeam(team), TeamImportResult.alreadyExists);
    expect(await first.importTeam(LocalTeam(id: 'another', name: 'Kangra Royals', shortName: 'KGR')),
      TeamImportResult.nameConflict);
    final cloud = (await first.watchTeams().first).single;
    expect(cloud.id, team.id);
    expect(cloud.players.single.id, 'p1');
    expect(cloud.name, 'Kangra Royals');
    expect(team.name, 'Kangra Kings');
  });
}
