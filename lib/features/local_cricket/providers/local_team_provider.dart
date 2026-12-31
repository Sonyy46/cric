import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/local_database.dart';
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
