import 'package:cric_app/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('theme starts dark and accepts light, system and dark selections', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.dark);
    final notifier = container.read(themeModeProvider.notifier);

    notifier.setMode(ThemeMode.light);
    expect(container.read(themeModeProvider), ThemeMode.light);

    notifier.setMode(ThemeMode.system);
    expect(container.read(themeModeProvider), ThemeMode.system);

    notifier.setMode(ThemeMode.dark);
    expect(container.read(themeModeProvider), ThemeMode.dark);
  });
}
