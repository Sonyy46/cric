
import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/match_catalog.dart';
import '../models/match_model.dart';
import 'match_provider.dart';
import 'preferences_provider.dart';

/// Bounded, on-device history; never fetches another API endpoint.
class MatchHistoryNotifier extends Notifier<List<MatchModel>> {
  @override
  List<MatchModel> build() {
    final preferences = ref.watch(preferencesProvider);
    // Never mix fictional demo fixtures into the real match archive.
    final key = ref.watch(isMockDataProvider)
        ? 'completed_matches_demo_v1' : 'completed_matches_real_v1';
    final stored = <MatchModel>[];
    for (final raw in preferences?.getStringList(key) ?? <String>[]) {
      try {
        final match = MatchModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        if (match.isCompleted && match.matchId.isNotEmpty) stored.add(match);
      } catch (_) {
        // A malformed cached entry must not prevent the app from opening.
      }
    }

    ref.listen<MatchState>(matchStateProvider, (previous, next) {
      if (next.isLoading || next.error != null || identical(previous?.matches, next.matches)) return;
      final merged = mergeCompletedMatches(state, next.matches);
      final encoded = _encode(merged);
      if (_same(_encode(state), encoded)) return;
      state = merged;
      unawaited(_persist(preferences, key, encoded));
    });

    final current = ref.read(matchStateProvider);
    final initial = mergeCompletedMatches(stored,
      current.error == null && !current.isLoading ? current.matches : const []);
    final encoded = _encode(initial);
    if (!_same(_encode(stored), encoded)) {
      unawaited(_persist(preferences, key, encoded));
    }
    return initial;
  }

  static List<String> _encode(List<MatchModel> matches) =>
      matches.map((match) => jsonEncode(match.toJson())).toList();

  static bool _same(List<String> a, List<String> b) =>
      a.length == b.length && List.generate(a.length, (i) => a[i] == b[i]).every((equal) => equal);

  static Future<void> _persist(SharedPreferences? prefs, String key, List<String> encoded) async {
    try {
      await prefs?.setStringList(key, encoded);
    } catch (_) {
      // Keep the in-memory archive if local storage is unavailable.
    }
  }
}

final matchHistoryProvider = NotifierProvider<MatchHistoryNotifier, List<MatchModel>>(
  MatchHistoryNotifier.new,
);

final matchCatalogProvider = Provider<List<MatchModel>>((ref) {
  final history = ref.watch(matchHistoryProvider);
  final current = ref.watch(matchStateProvider.select((value) => value.matches));
  return combineCatalog(history, current);
});
