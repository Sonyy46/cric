import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../models/match_model.dart';
import '../repositories/cricket_http_repository.dart';
import '../repositories/match_repository.dart';
import '../repositories/mock_match_repository.dart';

enum MatchFilter {
  all('All'),
  live('Live'),
  upcoming('Upcoming'),
  completed('Completed');

  final String label;
  const MatchFilter(this.label);
}

class MatchState {
  final List<MatchModel> matches;
  final MatchFilter filter;
  final bool isLoading;
  final String? error;

  const MatchState({
    this.matches = const [],
    this.filter = MatchFilter.all,
    this.isLoading = false,
    this.error,
  });

  List<MatchModel> get filteredMatches {
    switch (filter) {
      case MatchFilter.all:
        return matches;
      case MatchFilter.live:
        return matches.where((m) => m.isLive).toList();
      case MatchFilter.upcoming:
        return matches.where((m) => m.isUpcoming).toList();
      case MatchFilter.completed:
        return matches.where((m) => m.isCompleted).toList();
    }
  }

  /// Groups filtered matches by seriesId/seriesName
  Map<String, List<MatchModel>> get groupedByTournament {
    final Map<String, List<MatchModel>> grouped = {};
    for (final match in filteredMatches) {
      final key = match.seriesName;
      if (!grouped.containsKey(key)) {
        grouped[key] = [];
      }
      grouped[key]!.add(match);
    }
    return grouped;
  }

  MatchState copyWith({
    List<MatchModel>? matches,
    MatchFilter? filter,
    bool? isLoading,
    String? error,
  }) {
    return MatchState(
      matches: matches ?? this.matches,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Only a server URL (not an API key) is passed to Flutter.
final cricketProxyUrlProvider = Provider<String>((ref) {
  return const String.fromEnvironment('CRICKET_API_BASE_URL').trim();
});

final isMockDataProvider = Provider<bool>((ref) {
  return ref.watch(cricketProxyUrlProvider).isEmpty;
});

/// Use the real-data proxy whenever its URL is configured. Keep the explicit
/// mock mode for offline development and existing tests.
final matchRepositoryProvider = Provider<MatchRepository>((ref) {
  final url = ref.watch(cricketProxyUrlProvider);
  if (url.isEmpty) return MockMatchRepository();
  final client = http.Client();
  ref.onDispose(client.close);
  return CricketHttpRepository(baseUrl: url, client: client);
});

/// Riverpod Notifier for managing match state and filters.
class MatchNotifier extends Notifier<MatchState> {
  int _generation = 0;

  @override
  MatchState build() {
    final repository = ref.watch(matchRepositoryProvider);
    final generation = ++_generation;
    StreamSubscription<List<MatchModel>>? subscription;

    ref.onDispose(() {
      if (_generation == generation) _generation++;
      unawaited(subscription?.cancel());
    });

    // Start after build returns, so even a synchronous stream error cannot
    // access state before the Notifier is initialized.
    unawaited(Future<void>.microtask(() {
      if (generation != _generation) return;
      try {
        subscription = repository.watchMatches().listen(
          (matches) {
            if (generation != _generation) return;
            state = state.copyWith(matches: matches, isLoading: false, error: null);
          },
          onError: (Object error, StackTrace stackTrace) {
            if (generation != _generation) return;
            state = state.copyWith(
              isLoading: false,
              error: 'Failed to load matches: $error',
            );
          },
        );
      } catch (error) {
        if (generation != _generation) return;
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load matches: $error',
        );
      }
    }));
    return const MatchState(isLoading: true);
  }

  Future<void> fetchMatches() async {
    final generation = _generation;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repository = ref.read(matchRepositoryProvider);
      final matches = await repository.getMatches();
      if (generation != _generation) return;
      state = state.copyWith(matches: matches, isLoading: false);
    } catch (error) {
      if (generation != _generation) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load matches: $error',
      );
    }
  }

  void setFilter(MatchFilter filter) {
    state = state.copyWith(filter: filter);
  }

  Future<void> refresh() async {
    await fetchMatches();
  }
}

final matchStateProvider = NotifierProvider<MatchNotifier, MatchState>(() {
  return MatchNotifier();
});

/// Direct StreamProvider for components that prefer listening directly to the stream
final matchesStreamProvider = StreamProvider<List<MatchModel>>((ref) {
  final repository = ref.watch(matchRepositoryProvider);
  return repository.watchMatches();
});
