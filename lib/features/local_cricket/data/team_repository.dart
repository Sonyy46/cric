import '../models/local_team.dart';

abstract interface class TeamRepository {
  Stream<List<LocalTeam>> watchTeams();
  Future<LocalTeam> createTeam(String name, String shortName);
  Future<void> updateTeam(String id, String name, String shortName);
  Future<void> deleteTeam(String id);
  Future<void> savePlayer(String teamId, {
    String? playerId,
    required String name,
    required PlayerRole role,
    int? jersey,
    BattingStyle battingStyle = BattingStyle.unspecified,
    BowlingStyle bowlingStyle = BowlingStyle.unspecified,
    bool isCaptain = false,
  });
  Future<void> deletePlayer(String teamId, String playerId);
}

/// Shared roster mutations keep the same validation in local and cloud modes.
class RosterRules {
  static void checkTeam(String name, String shortName) {
    final error = validateRosterName(name, 'team name') ?? validateShortName(shortName);
    if (error != null) throw RosterException(error);
  }

  static LocalTeam savePlayer(LocalTeam team, LocalPlayer player, {required bool editing}) {
    final error = validateRosterName(player.name, 'player name') ??
        validateJersey(player.jersey?.toString());
    if (error != null) throw RosterException(error);
    if (editing && !team.players.any((p) => p.id == player.id)) {
      throw const RosterException('This player no longer exists.');
    }
    final otherPlayers = team.players.where((p) => p.id != player.id);
    if (otherPlayers.any((p) => p.name.toLowerCase() == player.name.toLowerCase())) {
      throw const RosterException('A player with this name already exists in this team.');
    }
    if (player.jersey != null && otherPlayers.any((p) => p.jersey == player.jersey)) {
      throw const RosterException('This jersey number is already in use.');
    }
    return team.withPlayers([
      for (final p in team.players)
        if (p.id == player.id) player
        else if (player.isCaptain && p.isCaptain) p.withCaptain(false)
        else p,
      if (!editing) player,
    ]);
  }

  static LocalTeam deletePlayer(LocalTeam team, String playerId) {
    if (!team.players.any((p) => p.id == playerId)) {
      throw const RosterException('This player no longer exists.');
    }
    return team.withPlayers(team.players.where((p) => p.id != playerId));
  }
}
