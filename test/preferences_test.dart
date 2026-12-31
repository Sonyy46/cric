
import 'package:cric_app/providers/favourites_provider.dart';
import 'package:cric_app/providers/preferences_provider.dart';
import 'package:cric_app/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bookmarks and appearance survive a new provider container', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = ProviderContainer(overrides: [preferencesProvider.overrideWithValue(prefs)]);
    await first.read(favouritesProvider.notifier).toggle('match-a');
    await first.read(favouritesProvider.notifier).toggle('match-b');
    await first.read(favouritesProvider.notifier).toggle('match-a');
    await first.read(themeModeProvider.notifier).setMode(ThemeMode.light);
    first.dispose();

    final second = ProviderContainer(overrides: [preferencesProvider.overrideWithValue(prefs)]);
    addTearDown(second.dispose);
    expect(second.read(favouritesProvider), {'match-b'});
    expect(second.read(themeModeProvider), ThemeMode.light);
    await second.read(favouritesProvider.notifier).clear();
    expect(second.read(favouritesProvider), isEmpty);
    expect(prefs.getStringList('favourite_matches'), isEmpty);
  });
}
