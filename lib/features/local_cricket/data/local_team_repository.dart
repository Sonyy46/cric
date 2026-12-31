import 'dart:math';
import 'package:sembast/sembast.dart';
import '../models/local_team.dart';
import 'team_repository.dart';

/// One record per team, including its roster. All mutations are transactional.
class LocalTeamRepository implements TeamRepository {
  LocalTeamRepository(this._open);
  final Future<Database> Function() _open;
  Future<Database>? _database;
  final _store = stringMapStoreFactory.store('teams_v1');

  Future<Database> get _db async {
    try {
      return await (_database ??= _open());
    } catch (_) {
      _database = null;
      rethrow;
    }
  }

  Future<void> close() async {
    final pending = _database;
    if (pending != null) {
      try { await (await pending).close(); } catch (_) {}
    }
  }

  @override
  Stream<List<LocalTeam>> watchTeams() async* {
    final db = await _db;
    yield* _store.query().onSnapshots(db).map((records) {
      final teams = records.map((r) => LocalTeam.fromJson(r.value)).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return List.unmodifiable(teams);
    });
  }

  String _newId() {
    final random = Random.secure();
    return '${DateTime.now().microsecondsSinceEpoch}-${random.nextInt(1 << 30).toRadixString(16)}';
  }

  Future<LocalTeam> _requireTeam(Transaction txn, String id) async {
    final json = await _store.record(id).get(txn);
    if (json == null) throw const RosterException('This team no longer exists.');
    return LocalTeam.fromJson(json);
  }

  Future<void> _checkName(Transaction txn, String name, String? excludeId) async {
    final records = await _store.find(txn);
    if (records.any((r) => r.key != excludeId &&
      (r.value['name'] as String).toLowerCase() == name.toLowerCase())) {
      throw const RosterException('A team with this name already exists.');
    }
  }

  @override
  Future<LocalTeam> createTeam(String name, String shortName) async {
    RosterRules.checkTeam(name, shortName);
    final team = LocalTeam(id: _newId(), name: name.trim(),
      shortName: shortName.trim().toUpperCase());
    final db = await _db;
    await db.transaction((txn) async {
      await _checkName(txn, team.name, null);
      await _store.record(team.id).put(txn, team.toJson());
    });
    return team;
  }

  @override
  Future<void> updateTeam(String id, String name, String shortName) async {
    RosterRules.checkTeam(name, shortName);
    final db = await _db;
    await db.transaction((txn) async {
      final team = await _requireTeam(txn, id);
      await _checkName(txn, name.trim(), id);
      await _store.record(id).put(txn,
        team.withDetails(name.trim(), shortName.trim().toUpperCase()).toJson());
    });
  }

  @override
  Future<void> deleteTeam(String id) async {
    final db = await _db;
    await db.transaction((txn) async {
      await _requireTeam(txn, id);
      await _store.record(id).delete(txn);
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
    final error = validateRosterName(name, 'player name') ?? validateJersey(jersey?.toString());
    if (error != null) throw RosterException(error);
    final player = LocalPlayer(id: playerId ?? _newId(), name: name.trim(),
      role: role, jersey: jersey, battingStyle: battingStyle,
      bowlingStyle: bowlingStyle, isCaptain: isCaptain);
    final db = await _db;
    await db.transaction((txn) async {
      final team = await _requireTeam(txn, teamId);
      final updated = RosterRules.savePlayer(team, player, editing: playerId != null);
      await _store.record(teamId).put(txn, updated.toJson());
    });
  }

  @override
  Future<void> deletePlayer(String teamId, String playerId) async {
    final db = await _db;
    await db.transaction((txn) async {
      final team = await _requireTeam(txn, teamId);
      await _store.record(teamId).put(txn, RosterRules.deletePlayer(team, playerId).toJson());
    });
  }
}
