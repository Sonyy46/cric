import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/match_model.dart';
import '../repositories/firestore_match_repository.dart';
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

/// Provider for the abstract MatchRepository.
///
/// Phase 1 (Active): Uses [MockMatchRepository] for offline local mock data.
/// Phase 2 (Commented): Swap to [FirestoreMatchRepository] when Firebase is configured.
final matchRepositoryProvider = Provider<MatchRepository>((ref) {
  return MockMatchRepository();
  // return FirestoreMatchRepository(); // Phase 2 (Uncomment when Firebase project is linked)
});

/// Riverpod Notifier for managing match state and filter
class MatchNotifier extends Notifier<MatchState> {
  @override
  MatchState build() {
    // Subscribe to watchMatches realtime stream
    _subscribeToStream();
    return const MatchState(isLoading: true);
  }

  void _subscribeToStream() {
    try {
      final repository = ref.read(matchRepositoryProvider);
      repository.watchMatches().listen(
        (matches) {
          state = state.copyWith(
            matches: matches,
            isLoading: false,
            error: null,
          );
        },
        onError: (e) {
          state = state.copyWith(
            isLoading: false,
            error: 'Failed to load matches: ${e.toString()}',
          );
        },
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load matches: ${e.toString()}',
      );
    }
  }

  Future<void> fetchMatches() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repository = ref.read(matchRepositoryProvider);
      final matches = await repository.getMatches();
      state = state.copyWith(
        matches: matches,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load matches: ${e.toString()}',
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
