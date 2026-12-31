import 'team_model.dart';

enum MatchStatus {
  live,
  upcoming,
  completed,
  stale;

  static MatchStatus fromString(String statusStr) {
    switch (statusStr.toLowerCase()) {
      case 'live':
        return MatchStatus.live;
      case 'upcoming':
      case 'scheduled':
        return MatchStatus.upcoming;
      case 'completed':
      case 'ended':
      case 'result':
        return MatchStatus.completed;
      case 'stale':
      case 'unverified':
        return MatchStatus.stale;
      default:
        return MatchStatus.stale;
    }
  }

  String toValue() {
    return name;
  }
}

class MatchModel {
  final String matchId;
  final String seriesId;
  final String seriesName;
  final TeamModel team1;
  final TeamModel team2;
  final MatchStatus status;
  final String? team1Score;
  final String? team1Overs;
  final String? team2Score;
  final String? team2Overs;
  final String? battingTeam; // 'team1', 'team2', or null
  final String? statusReason; // freshness reason when status is stale
  final String? statusNote; // e.g. "MI need 5 runs in 16 balls"
  final String? venue;
  final DateTime? matchDate;
  final DateTime? updatedAt;
  final String? matchType; // e.g., T20, T20I, ODI, Test
  final String? target;
  final List<String>? recentBalls;

  const MatchModel({
    required this.matchId,
    required this.seriesId,
    required this.seriesName,
    required this.team1,
    required this.team2,
    required this.status,
    this.team1Score,
    this.team1Overs,
    this.team2Score,
    this.team2Overs,
    this.battingTeam,
    this.statusReason,
    this.statusNote,
    this.venue,
    this.matchDate,
    this.updatedAt,
    this.matchType,
    this.target,
    this.recentBalls,
  });

  bool get isLive => status == MatchStatus.live;
  bool get isCompleted => status == MatchStatus.completed;
  bool get isUpcoming => status == MatchStatus.upcoming;
  bool get isStale => status == MatchStatus.stale;
  String get displayStatusNote => isStale
      ? (team1Score != null || team2Score != null ? 'Last reported score · match status unverified' : 'Match status unverified')
      : statusNote?.trim().isNotEmpty == true ? statusNote!
      : isUpcoming ? 'Scheduled match' : isLive ? 'Match in progress' : 'Match completed';

  String? get freshnessExplanation => !isStale ? null : switch (statusReason) {
    'past_expected_duration' => 'The scheduled match is older than expected for its format. The provider has not supplied a confirmed result.',
    'missing_start' => 'The provider did not supply a reliable start time.',
    'future_start' => 'The reported live status conflicts with its scheduled start time.',
    'refresh_failed' => 'The score feed could not be refreshed. Live status cannot be confirmed.',
    'old_snapshot' => 'The last successful score fetch is too old to confirm live play.',
    _ => 'The match status could not be confirmed from the score provider.',
  };

  /// Real-score safety guard; mock samples are not reclassified by app state.
  MatchModel withFreshness(DateTime now, {bool refreshFailed = false}) {
    if (!isLive && !isUpcoming) return this;
    final format = (matchType ?? '').toUpperCase().replaceAll(RegExp(r'[\\s_-]+'), '');
    final limit = {'T10', 'T20', 'T20I', 'IT20', 'T100', 'HUNDRED', 'THEHUNDRED'}.contains(format)
      ? const Duration(hours: 12)
      : {'ODI', 'OD', 'ONEDAY', 'LISTA', '50OVER'}.contains(format)
        ? const Duration(hours: 24) : const Duration(days: 6);
    String? reason;
    if (matchDate != null && now.difference(matchDate!).compareTo(limit) >= 0) {
      reason = 'past_expected_duration';
    } else if (isLive) {
      if (matchDate == null) {
        reason = 'missing_start';
      } else if (matchDate!.isAfter(now.add(const Duration(minutes: 30)))) {
        reason = 'future_start';
      } else if (refreshFailed) {
        reason = 'refresh_failed';
      } else if (updatedAt == null || now.difference(updatedAt!).compareTo(const Duration(hours: 1)) >= 0) {
        reason = 'old_snapshot';
      }
    }
    return reason == null ? this : copyWith(status: MatchStatus.stale, statusReason: reason);
  }

  bool get isTeam1Batting => !isStale && battingTeam == 'team1';
  bool get isTeam2Batting => !isStale && battingTeam == 'team2';

  factory MatchModel.fromJson(Map<String, dynamic> json) {
    return MatchModel(
      matchId: json['matchId'] as String? ?? '',
      seriesId: json['seriesId'] as String? ?? '',
      seriesName: json['seriesName'] as String? ?? 'Unknown Series',
      team1: TeamModel.fromJson(json['team1'] as Map<String, dynamic>? ?? {}),
      team2: TeamModel.fromJson(json['team2'] as Map<String, dynamic>? ?? {}),
      status: MatchStatus.fromString(json['status'] as String? ?? 'upcoming'),
      team1Score: json['team1Score'] as String?,
      team1Overs: json['team1Overs'] as String?,
      team2Score: json['team2Score'] as String?,
      team2Overs: json['team2Overs'] as String?,
      battingTeam: json['battingTeam'] as String?,
      statusReason: json['statusReason'] as String?,
      statusNote: json['statusNote'] as String?,
      venue: json['venue'] as String?,
      matchDate: json['matchDate'] != null
          ? DateTime.tryParse(json['matchDate'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
      matchType: json['matchType'] as String?,
      target: json['target'] as String?,
      recentBalls: (json['recentBalls'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'matchId': matchId,
      'seriesId': seriesId,
      'seriesName': seriesName,
      'team1': team1.toJson(),
      'team2': team2.toJson(),
      'status': status.toValue(),
      'team1Score': team1Score,
      'team1Overs': team1Overs,
      'team2Score': team2Score,
      'team2Overs': team2Overs,
      'battingTeam': battingTeam,
      'statusReason': statusReason,
      'statusNote': statusNote,
      'venue': venue,
      'matchDate': matchDate?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'matchType': matchType,
      'target': target,
      'recentBalls': recentBalls,
    };
  }

  MatchModel copyWith({
    String? matchId,
    String? seriesId,
    String? seriesName,
    TeamModel? team1,
    TeamModel? team2,
    MatchStatus? status,
    String? team1Score,
    String? team1Overs,
    String? team2Score,
    String? team2Overs,
    String? battingTeam,
    String? statusReason,
    String? statusNote,
    String? venue,
    DateTime? matchDate,
    DateTime? updatedAt,
    String? matchType,
    String? target,
    List<String>? recentBalls,
  }) {
    return MatchModel(
      matchId: matchId ?? this.matchId,
      seriesId: seriesId ?? this.seriesId,
      seriesName: seriesName ?? this.seriesName,
      team1: team1 ?? this.team1,
      team2: team2 ?? this.team2,
      status: status ?? this.status,
      team1Score: team1Score ?? this.team1Score,
      team1Overs: team1Overs ?? this.team1Overs,
      team2Score: team2Score ?? this.team2Score,
      team2Overs: team2Overs ?? this.team2Overs,
      battingTeam: battingTeam ?? this.battingTeam,
      statusReason: statusReason ?? this.statusReason,
      statusNote: statusNote ?? this.statusNote,
      venue: venue ?? this.venue,
      matchDate: matchDate ?? this.matchDate,
      updatedAt: updatedAt ?? this.updatedAt,
      matchType: matchType ?? this.matchType,
      target: target ?? this.target,
      recentBalls: recentBalls ?? this.recentBalls,
    );
  }
}
