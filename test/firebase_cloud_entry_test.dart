import 'package:cric_app/features/local_cricket/providers/firebase_roster_provider.dart';
import 'package:cric_app/features/local_cricket/screens/cloud_account_screen.dart';
import 'package:cric_app/features/local_cricket/screens/roster_forms.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('placeholder Firebase config is not used for real accounts', () {
    const placeholder = FirebaseOptions(apiKey: 'demo-api-key-cric-app', appId: 'demo',
      messagingSenderId: '123', projectId: 'criclive-demo');
    expect(isConfiguredFirebaseOptions(placeholder), false);
  });

  testWidgets('without Firebase config, account screen provides setup feedback and device entry', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [firebaseConfigurationAvailableProvider.overrideWithValue(false)],
      child: const MaterialApp(home: CloudAccountScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Connect Firebase'), findsOneWidget);
    expect(find.text('Teams on this device'), findsOneWidget);
  });

  testWidgets('cloud roster forms are locked without the corresponding user', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [firebaseRosterUserProvider.overrideWith((ref) => Stream.value(null))],
      child: const MaterialApp(home: TeamFormScreen(ownerUid: 'owner-a')),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(CloudSessionExpiredScreen), findsOneWidget);
    expect(find.text('Save team'), findsNothing);
  });
}
