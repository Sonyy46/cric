import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/app_colors.dart';
import 'providers/preferences_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SharedPreferences? preferences;
  try {
    preferences = await SharedPreferences.getInstance();
  } catch (_) {
    // The app remains usable with session-only settings if storage is unavailable.
  }
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => ProviderScope(
        overrides: [preferencesProvider.overrideWithValue(preferences)],
        child: const CricApp(),
      ),
    ),
  );
}

class CricApp extends ConsumerWidget {
  const CricApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'CricLive',
      debugShowCheckedModeBanner: false,
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
      theme: _buildTheme(Brightness.light, AppColors.light),
      darkTheme: _buildTheme(Brightness.dark, AppColors.dark),
      themeMode: themeMode,
      home: const SplashScreen(),
    );
  }

  ThemeData _buildTheme(Brightness brightness, AppColors colors) {
    final base = ThemeData(
      brightness: brightness,
      useMaterial3: true,
    );
    return base.copyWith(
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      cardColor: colors.cardBg,
      dialogTheme: DialogThemeData(backgroundColor: colors.surface),
      colorScheme: ColorScheme.fromSeed(
        seedColor: colors.primary,
        brightness: brightness,
      ).copyWith(
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        secondary: colors.accent,
        onSecondary: colors.onAccent,
        surface: colors.surface,
        onSurface: colors.textPrimary,
        error: colors.liveRed,
        onError: colors.onLive,
        outline: colors.border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      textTheme: GoogleFonts.outfitTextTheme(base.textTheme),
    );
  }
}
