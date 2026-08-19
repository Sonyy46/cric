import '../models/match_model.dart';

abstract class MatchRepository {
  /// Fetches all available matches (one-time fetch)
  Future<List<MatchModel>> getMatches();

  /// Realtime stream of matches (emits live updates as Firestore data changes)
  Stream<List<MatchModel>> watchMatches();

  /// Fetches a specific match by ID
  Future<MatchModel?> getMatchById(String matchId);
}
