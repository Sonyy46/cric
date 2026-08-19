import '../models/match_model.dart';
import '../models/team_model.dart';
import 'match_repository.dart';

/// Phase 1 Implementation of [MatchRepository] using local mock data.
///
/// NOTE: All data below are FICTIONAL DEMO VALUES created strictly for UI/Architecture testing in Phase 1.
/// They do NOT represent real live cricket scores or real-time match events.
class MockMatchRepository implements MatchRepository {
  static final List<MatchModel> _mockMatches = [
    // Tournament 1: IPL 2026 (Mock)
    MatchModel(
      matchId: 'mock_ipl_01',
      seriesId: 'series_ipl_2026',
      seriesName: 'IPL 2026 [MOCK DEMO]',
      matchType: 'T20',
      team1: const TeamModel(
        name: 'Mumbai Indians',
        shortName: 'MI',
      ),
      team2: const TeamModel(
        name: 'Chennai Super Kings',
        shortName: 'CSK',
      ),
      status: MatchStatus.live,
      team1Score: '145/4',
      team1Overs: '17.2',
      team2Score: '141/7',
      team2Overs: '20.0',
      battingTeam: 'team1',
      statusNote: 'MI need 12 runs in 16 balls (Mock)',
      target: '142',
      venue: 'Wankhede Stadium, Mumbai',
      matchDate: DateTime.now().subtract(const Duration(hours: 2)),
      updatedAt: DateTime.now(),
      recentBalls: ['1', '4', 'W', '6', '0', '1'],
    ),
    MatchModel(
      matchId: 'mock_ipl_02',
      seriesId: 'series_ipl_2026',
      seriesName: 'IPL 2026 [MOCK DEMO]',
      matchType: 'T20',
      team1: const TeamModel(
        name: 'Royal Challengers Bengaluru',
        shortName: 'RCB',
      ),
      team2: const TeamModel(
        name: 'Kolkata Knight Riders',
        shortName: 'KKR',
      ),
      status: MatchStatus.live,
      team1Score: '198/5',
      team1Overs: '20.0',
      team2Score: '112/3',
      team2Overs: '12.4',
      battingTeam: 'team2',
      statusNote: 'KKR need 87 runs in 44 balls (Mock)',
      target: '199',
      venue: 'M. Chinnaswamy Stadium, Bengaluru',
      matchDate: DateTime.now().subtract(const Duration(hours: 3)),
      updatedAt: DateTime.now(),
      recentBalls: ['2', '0', '4', '1', '6', 'W'],
    ),

    // Tournament 2: Asia Cup 2026 (Mock)
    MatchModel(
      matchId: 'mock_asia_01',
      seriesId: 'series_asia_2026',
      seriesName: 'Asia Cup 2026 [MOCK DEMO]',
      matchType: 'ODI',
      team1: const TeamModel(
        name: 'India',
        shortName: 'IND',
      ),
      team2: const TeamModel(
        name: 'Sri Lanka',
        shortName: 'SL',
      ),
      status: MatchStatus.live,
      team1Score: '180/3',
      team1Overs: '18.4',
      team2Score: '176/8',
      team2Overs: '20.0',
      battingTeam: 'team1',
      statusNote: 'IND need 6 runs in 8 balls (Mock)',
      target: '177',
      venue: 'R. Premadasa Stadium, Colombo',
      matchDate: DateTime.now().subtract(const Duration(hours: 1)),
      updatedAt: DateTime.now(),
      recentBalls: ['0', '1', '6', '1', '2', '4'],
    ),
    MatchModel(
      matchId: 'mock_asia_02',
      seriesId: 'series_asia_2026',
      seriesName: 'Asia Cup 2026 [MOCK DEMO]',
      matchType: 'T20I',
      team1: const TeamModel(
        name: 'Pakistan',
        shortName: 'PAK',
      ),
      team2: const TeamModel(
        name: 'Bangladesh',
        shortName: 'BAN',
      ),
      status: MatchStatus.completed,
      team1Score: '165/6',
      team1Overs: '20.0',
      team2Score: '166/4',
      team2Overs: '19.1',
      battingTeam: null,
      statusNote: 'BAN won by 6 wickets (Mock)',
      venue: 'Gaddafi Stadium, Lahore',
      matchDate: DateTime.now().subtract(const Duration(days: 1)),
      updatedAt: DateTime.now().subtract(const Duration(days: 1)),
      recentBalls: ['4', '1', '2', '6'],
    ),

    // Tournament 3: T20 World Cup 2026 (Mock)
    MatchModel(
      matchId: 'mock_wc_01',
      seriesId: 'series_wc_2026',
      seriesName: 'ICC T20 World Cup 2026 [MOCK DEMO]',
      matchType: 'T20I',
      team1: const TeamModel(
        name: 'Australia',
        shortName: 'AUS',
      ),
      team2: const TeamModel(
        name: 'England',
        shortName: 'ENG',
      ),
      status: MatchStatus.upcoming,
      team1Score: null,
      team1Overs: null,
      team2Score: null,
      team2Overs: null,
      battingTeam: null,
      statusNote: 'Match starts today at 7:30 PM (Mock)',
      venue: 'Melbourne Cricket Ground, Melbourne',
      matchDate: DateTime.now().add(const Duration(hours: 4)),
      updatedAt: DateTime.now(),
      recentBalls: null,
    ),
  ];

  @override
  Future<List<MatchModel>> getMatches() async {
    // Simulate brief asynchronous delay to mimic repository fetching
    await Future.delayed(const Duration(milliseconds: 300));
    return List.from(_mockMatches);
  }

  @override
  Stream<List<MatchModel>> watchMatches() async* {
    // Yield current mock list and emit updates on refresh
    yield await getMatches();
  }

  @override
  Future<MatchModel?> getMatchById(String matchId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    try {
      return _mockMatches.firstWhere((m) => m.matchId == matchId);
    } catch (_) {
      return null;
    }
  }
}
