import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/match_model.dart';
import 'match_repository.dart';

class FirestoreMatchRepository implements MatchRepository {
  final FirebaseFirestore? _customFirestore;

  FirestoreMatchRepository({FirebaseFirestore? firestore})
      : _customFirestore = firestore;

  FirebaseFirestore? get _firestore {
    if (_customFirestore != null) return _customFirestore;
    if (Firebase.apps.isEmpty) return null;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<MatchModel>> getMatches() async {
    final firestore = _firestore;
    if (firestore == null) {
      throw Exception(
        'Firebase is not initialized. Please run "flutterfire configure" to link your Firebase project.',
      );
    }
    try {
      final snapshot = await firestore.collection('matches').get();
      return snapshot.docs
          .map((doc) => _parseDocument(doc))
          .whereType<MatchModel>()
          .toList();
    } catch (e) {
      throw Exception('Firestore getMatches failed: ${e.toString()}');
    }
  }

  @override
  Stream<List<MatchModel>> watchMatches() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.error(
        'Firebase is not initialized.\n\nPlease run "flutterfire configure" in your project directory to connect your actual Firebase project.',
      );
    }
    try {
      return firestore.collection('matches').snapshots().map((snapshot) {
        final matches = <MatchModel>[];
        for (final doc in snapshot.docs) {
          final parsed = _parseDocument(doc);
          if (parsed != null) {
            matches.add(parsed);
          }
        }
        return matches;
      });
    } catch (e) {
      return Stream.error(
        'Firestore stream connection error: ${e.toString()}\n\nPlease verify your Firebase configuration.',
      );
    }
  }

  @override
  Future<MatchModel?> getMatchById(String matchId) async {
    final firestore = _firestore;
    if (firestore == null) return null;
    try {
      final doc = await firestore.collection('matches').doc(matchId).get();
      if (!doc.exists) return null;
      return _parseDocument(doc);
    } catch (_) {
      return null;
    }
  }

  /// Safely parse a Firestore document into a [MatchModel].
  /// Ignores malformed documents without throwing exceptions.
  MatchModel? _parseDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    if (!doc.exists || doc.data() == null) return null;
    try {
      final data = doc.data()!;
      // Inject document ID if missing in payload
      data['matchId'] = data['matchId'] ?? doc.id;
      return MatchModel.fromJson(data);
    } catch (e) {
      // Log or handle malformed document silently
      return null;
    }
  }
}
