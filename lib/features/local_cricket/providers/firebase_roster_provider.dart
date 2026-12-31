import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../firebase_options.dart';

/// The checked-in configuration is a demo placeholder until FlutterFire is run.
bool hasFirebaseConfiguration() {
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    return isConfiguredFirebaseOptions(options);
  } catch (_) {
    return false;
  }
}

bool isConfiguredFirebaseOptions(FirebaseOptions options) =>
    options.apiKey.isNotEmpty && options.apiKey != 'demo-api-key-cric-app' &&
    options.projectId.isNotEmpty && options.appId.isNotEmpty;

final firebaseConfigurationAvailableProvider = Provider<bool>((ref) => hasFirebaseConfiguration());

/// Initialize only when the cloud section is opened. The score feed and local
/// database keep working even if Firebase isn't configured or is unreachable.
final firebaseRosterAppProvider = FutureProvider<FirebaseApp>((ref) async {
  if (!ref.watch(firebaseConfigurationAvailableProvider)) {
    throw StateError('Link a real Firebase project with FlutterFire first.');
  }
  final options = DefaultFirebaseOptions.currentPlatform;
  if (Firebase.apps.isNotEmpty) {
    final existing = Firebase.app();
    if (existing.options.projectId != options.projectId || existing.options.appId != options.appId) {
      throw StateError('Restart the app after changing Firebase projects.');
    }
    return existing;
  }
  return Firebase.initializeApp(options: options);
});

final firebaseRosterAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instanceFor(app: ref.watch(firebaseRosterAppProvider).requireValue);
});

final firebaseRosterUserProvider = StreamProvider<User?>((ref) async* {
  final app = await ref.watch(firebaseRosterAppProvider.future);
  yield* FirebaseAuth.instanceFor(app: app).authStateChanges();
});

final firebaseRosterFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instanceFor(app: ref.watch(firebaseRosterAppProvider).requireValue);
});
