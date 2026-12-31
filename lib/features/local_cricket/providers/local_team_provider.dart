import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/local_database.dart';
import '../data/team_repository.dart';
import '../data/firestore_team_repository.dart';
import 'firebase_roster_provider.dart';
import '../data/local_team_repository.dart';
import '../models/local_team.dart';

final localTeamRepositoryProvider = Provider<LocalTeamRepository>((ref) {
  final repository = LocalTeamRepository(openLocalCricketDatabase);
  ref.onDispose(() => unawaited(repository.close()));
  return repository;
});

final localTeamsProvider = StreamProvider<List<LocalTeam>>((ref) {
  return ref.watch(localTeamRepositoryProvider).watchTeams();
});

 
/// A null owner means the original on-device database; a UID means only that
/// account's private Firestore collection. There is no silent storage fallback.
final rosterRepositoryProvider = Provider.family<TeamRepository, String?>((ref, ownerUid) {
  if (ownerUid == null) return ref.watch(localTeamRepositoryProvider);
  final user = ref.watch(firebaseRosterUserProvider).valueOrNull;
  if (user?.uid != ownerUid) throw const RosterException('Sign in again to access your cloud teams.');
  return FirestoreTeamRepository(ref.watch(firebaseRosterFirestoreProvider), ownerUid);
});

final rosterTeamsProvider = StreamProvider.autoDispose.family<List<LocalTeam>, String?>((ref, ownerUid) {
  return ref.watch(rosterRepositoryProvider(ownerUid)).watchTeams();
});
