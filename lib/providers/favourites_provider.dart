import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'preferences_provider.dart';

class FavouritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => Set.unmodifiable(
    ref.watch(preferencesProvider)?.getStringList('favourite_matches') ?? <String>[],
  );

  Future<void> toggle(String id) async {
    final next = {...state};
    if (!next.add(id)) next.remove(id);
    state = Set.unmodifiable(next);
    await ref.read(preferencesProvider)?.setStringList('favourite_matches', next.toList());
  }

  Future<void> clear() async {
    state = const {};
    await ref.read(preferencesProvider)?.setStringList('favourite_matches', []);
  }
}

final favouritesProvider = NotifierProvider<FavouritesNotifier, Set<String>>(
  FavouritesNotifier.new,
);
