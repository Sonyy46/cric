import 'package:cloud_firestore/cloud_firestore.dart';
import '../../repositories/mock_match_repository.dart';

/// Development utility to seed initial mock cricket data into Firestore.
///
/// NOTE: Strictly for dev/testing before CricAPI integration.
class FirestoreSeedService {
  static Future<void> seedMockMatches({bool overwrite = false}) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final matchesRef = firestore.collection('matches');

      // Check if collection already has documents
      if (!overwrite) {
        final snapshot = await matchesRef.limit(1).get();
        if (snapshot.docs.isNotEmpty) {
          // Already seeded
          return;
        }
      }

      final mockRepo = MockMatchRepository();
      final mockMatches = await mockRepo.getMatches();

      final batch = firestore.batch();
      for (final match in mockMatches) {
        final docRef = matchesRef.doc(match.matchId);
        batch.set(docRef, match.toJson(), SetOptions(merge: true));
      }

      await batch.commit();
    } catch (e) {
      // Ignored if offline or uninitialized
    }
  }
}
