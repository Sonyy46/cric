enum PlayerRole {
  batter('Batter', 'Batters'),
  bowler('Bowler', 'Bowlers'),
  allRounder('All-rounder', 'All-rounders'),
  wicketkeeper('Wicketkeeper', 'Wicketkeepers');

  const PlayerRole(this.label, this.plural);
  final String label;
  final String plural;
}

enum BattingStyle {
  unspecified('Not specified'),
  rightHanded('Right-handed'),
  leftHanded('Left-handed');

  const BattingStyle(this.label);
  final String label;
}

enum BowlingStyle {
  unspecified('Not specified'),
  rightArmPace('Right-arm pace'),
  leftArmPace('Left-arm pace'),
  rightArmSpin('Right-arm spin'),
  leftArmSpin('Left-arm spin');

  const BowlingStyle(this.label);
  final String label;
}

class LocalPlayer {
  const LocalPlayer({
    required this.id,
    required this.name,
    required this.role,
    this.jersey,
    this.battingStyle = BattingStyle.unspecified,
    this.bowlingStyle = BowlingStyle.unspecified,
    this.isCaptain = false,
  });

  final String id;
  final String name;
  final PlayerRole role;
  final int? jersey;
  final BattingStyle battingStyle;
  final BowlingStyle bowlingStyle;
  final bool isCaptain;

  LocalPlayer withCaptain(bool captain) => LocalPlayer(
    id: id, name: name, role: role, jersey: jersey,
    battingStyle: battingStyle, bowlingStyle: bowlingStyle, isCaptain: captain,
  );

  Map<String, Object?> toJson() => {
    'id': id, 'name': name, 'role': role.name, 'jersey': jersey,
    'battingStyle': battingStyle.name, 'bowlingStyle': bowlingStyle.name,
    'isCaptain': isCaptain,
  };

  factory LocalPlayer.fromJson(Map<String, Object?> json) => LocalPlayer(
    id: json['id'] as String,
    name: json['name'] as String,
    role: PlayerRole.values.byName(json['role'] as String),
    jersey: json['jersey'] as int?,
    battingStyle: BattingStyle.values.byName(json['battingStyle'] as String),
    bowlingStyle: BowlingStyle.values.byName(json['bowlingStyle'] as String),
    isCaptain: json['isCaptain'] as bool? ?? false,
  );
}

class LocalTeam {
  LocalTeam({
    required this.id,
    required this.name,
    required this.shortName,
    Iterable<LocalPlayer> players = const [],
  }) : players = List.unmodifiable(players);

  final String id;
  final String name;
  final String shortName;
  final List<LocalPlayer> players;

  int count(PlayerRole role) => players.where((p) => p.role == role).length;

  LocalTeam withDetails(String name, String shortName) => LocalTeam(
    id: id, name: name, shortName: shortName, players: players,
  );

  LocalTeam withPlayers(Iterable<LocalPlayer> players) => LocalTeam(
    id: id, name: name, shortName: shortName, players: players,
  );

  Map<String, Object?> toJson() => {
    'id': id, 'name': name, 'shortName': shortName,
    'players': players.map((p) => p.toJson()).toList(),
  };

  factory LocalTeam.fromJson(Map<String, Object?> json) => LocalTeam(
    id: json['id'] as String,
    name: json['name'] as String,
    shortName: json['shortName'] as String,
    players: (json['players'] as List).map(
      (p) => LocalPlayer.fromJson(Map<String, Object?>.from(p as Map)),
    ),
  );
}

class RosterException implements Exception {
  const RosterException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Forms and the repository share the same rules.
String? validateRosterName(String? value, String label) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Enter a $label';
  if (name.length > 60) return 'Use 60 characters or fewer';
  return null;
}

String? validateShortName(String? value) {
  final code = value?.trim() ?? '';
  if (!RegExp(r'^[a-zA-Z0-9]{2,6}$').hasMatch(code)) {
    return 'Use 2–6 letters or numbers';
  }
  return null;
}

String? validateJersey(String? value) {
  final number = value?.trim() ?? '';
  if (number.isEmpty) return null;
  if (!RegExp(r'^[0-9]{1,3}$').hasMatch(number)) {
    return 'Enter a jersey number from 0 to 999';
  }
  return null;
}
