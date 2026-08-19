import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cric_app/main.dart';
import 'package:cric_app/providers/match_provider.dart';
import 'package:cric_app/repositories/mock_match_repository.dart';

void main() {
  testWidgets('CricApp renders SplashScreen and transitions to HomeScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          matchRepositoryProvider.overrideWithValue(MockMatchRepository()),
        ],
        child: const CricApp(),
      ),
    );

    // Initial Splash Screen
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('CRICLIVE'), findsOneWidget);

    // Advance timer past SplashScreen timer (3500ms)
    await tester.pump(const Duration(milliseconds: 3600));
    // Advance frame for PageRouteBuilder transition (600ms)
    await tester.pump(const Duration(milliseconds: 700));

    // HomeScreen verified
    expect(find.text('CRICKET LIVE'), findsOneWidget);
    expect(find.text('IPL 2026 [MOCK DEMO]'), findsOneWidget);
  });
}
