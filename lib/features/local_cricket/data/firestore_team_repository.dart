import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/local_team.dart';
import 'team_repository.dart';

enum TeamImportResult { imported, alreadyExists, nameConflict, tooLarge }

/// Private, account-scoped teams. The roster and name index are written atomically.
class FirestoreTeamRepository implements TeamRepository {
  FirestoreTeamRepository(this._firestore, this.uid);
  final FirebaseFirestore _firestore;
  final String uid;
  static const maxPlayers = 100;

  CollectionReference<Map<String, dynamic>> get _teams =>
      _firestore.collection('users').doc(uid).collection('teams');
  CollectionReference<Map<String, dynamic>> get _names =>
      _firestore.collection('users').doc(uid).collection('teamNames');

  static String nameKey(String name) =>
      base64Url.encode(utf8.encode(name.trim().toLowerCase())).replaceAll('=', '');

  Map<String, dynamic> _data(LocalTeam team) => {
    ...team.toJson(), 'nameKey': nameKey(team.name),
  };

  LocalTeam _parse(DocumentSnapshot<Map<String, dynamic>> doc) =>
      LocalTeam.fromJson({...doc.data()!, 'id': doc.id});

  Future<LocalTeam> _requireTeam(Transaction txn, String id) async {
    final doc = await txn.get(_teams.doc(id));
    if (!doc.exists) throw const RosterException('This team no longer exists.');
    return _parse(doc);
  }

  void _checkSize(LocalTeam team) {
    if (team.players.length > maxPlayers) {
      throw const RosterException('Cloud teams support up to 100 players.');
    }
  }

  @override
  Stream<List<LocalTeam>> watchTeams() => _teams.snapshots().map((snapshot) {
    final teams = snapshot.docs.map(_parse).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return List.unmodifiable(teams);
  });

  @override
  Future<LocalTeam> createTeam(String name, String shortName) async {
    RosterRules.checkTeam(name, shortName);
    final team = LocalTeam(id: _teams.doc().id, name: name.trim(),
      shortName: shortName.trim().toUpperCase());
    final result = await importTeam(team);
    if (result != TeamImportResult.imported) {
      throw const RosterException('A team with this name already exists.');
    }
    return team;
  }

  /// Copies an entire device roster with stable IDs. Never overwrites cloud data.
  /// Repeating the import safely skips teams already copied, even if later renamed.
  Future<TeamImportResult> importTeam(LocalTeam team) async {
    RosterRules.checkTeam(team.name, team.shortName);
    if (team.players.length > maxPlayers) return TeamImportResult.tooLarge;
    final teamRef = _teams.doc(team.id);
    final nameRef = _names.doc(nameKey(team.name));
    return _firestore.runTransaction<TeamImportResult>((txn) async {
      final existing = await txn.get(teamRef);
      final reserved = await txn.get(nameRef);
      if (existing.exists) return TeamImportResult.alreadyExists;
      if (reserved.exists) return TeamImportResult.nameConflict;
      txn.set(teamRef, _data(team));
      txn.set(nameRef, {'teamId': team.id});
      return TeamImportResult.imported;
    });
  }

  @override
  Future<void> updateTeam(String id, String name, String shortName) async {
    RosterRules.checkTeam(name, shortName);
    await _firestore.runTransaction<void>((txn) async {
      final team = await _requireTeam(txn, id);
      final oldKey = nameKey(team.name);
      final nextKey = nameKey(name);
      if (oldKey != nextKey) {
        final next = await txn.get(_names.doc(nextKey));
        if (next.exists) throw const RosterException('A team with this name already exists.');
        txn.delete(_names.doc(oldKey));
        txn.set(_names.doc(nextKey), {'teamId': id});
      }
      txn.set(_teams.doc(id), _data(team.withDetails(name.trim(), shortName.trim().toUpperCase())));
    });
  }

  @override
  Future<void> deleteTeam(String id) async {
    await _firestore.runTransaction<void>((txn) async {
      final team = await _requireTeam(txn, id);
      txn.delete(_names.doc(nameKey(team.name)));
      txn.delete(_teams.doc(id));
    });
  }

  @override
  Future<void> savePlayer(String teamId, {
    String? playerId,
    required String name,
    required PlayerRole role,
    int? jersey,
    BattingStyle battingStyle = BattingStyle.unspecified,
    BowlingStyle bowlingStyle = BowlingStyle.unspecified,
    bool isCaptain = false,
  }) async {
    final player = LocalPlayer(id: playerId ?? _teams.doc().id,
      name: name.trim(), role: role, jersey: jersey, battingStyle: battingStyle,
      bowlingStyle: bowlingStyle, isCaptain: isCaptain);
    await _firestore.runTransaction<void>((txn) async {
      final team = await _requireTeam(txn, teamId);
      final next = RosterRules.savePlayer(team, player, editing: playerId != null);
      _checkSize(next);
      txn.set(_teams.doc(teamId), _data(next));
    });
  }

  @override
  Future<void> deletePlayer(String teamId, String playerId) async {
    await _firestore.runTransaction<void>((txn) async {
      final team = await _requireTeam(txn, teamId);
      txn.set(_teams.doc(teamId), _data(RosterRules.deletePlayer(team, playerId)));
    });
  }
}
