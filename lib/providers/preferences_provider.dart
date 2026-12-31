import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Injected once at startup. Null permits in-memory use in tests or if storage fails.
final preferencesProvider = Provider<SharedPreferences?>((ref) => null);
