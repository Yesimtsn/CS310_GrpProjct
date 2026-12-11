import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_accounts.dart';

void main() {
  testWidgets('a saved session opens Home without logging in', (tester) async {
    final repo = testAccounts();
    await repo.signIn(demoEmail, demoPassword);

    await tester.pumpWidget(testApp(accounts: repo));
    // Spinner while the profile loads, then Home.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Welcome to SuMeet'), findsNothing);
  });

  testWidgets('logout goes to Login and back cannot reach Home', (
    tester,
  ) async {
    final repo = testAccounts();
    await repo.signIn(demoEmail, demoPassword);
    await tester.pumpWidget(testApp(accounts: repo));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Log out'));
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to SuMeet'), findsOneWidget);
    expect(repo.currentUid, isNull);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.canPop(), isFalse);

    // System back button does not bring Home back.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('wrong password shows the message from the auth layer', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    await tester.enterText(
      find.widgetWithText(TextFormField, 'University email'),
      demoEmail,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'wrongpass',
    );
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect email or password'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('forgot password sends a reset link', (tester) async {
    // Small phone with large text: the dialog must not overflow.
    tester.view.physicalSize = const Size(320, 568) * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    final repo = testAccounts();
    await tester.pumpWidget(testApp(accounts: repo));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'University email'),
      demoEmail,
    );
    await tester.ensureVisible(find.text('Forgot password?'));
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset password'), findsOneWidget);

    await tester.tap(find.text('Send link'));
    await tester.pumpAndSettle();
    expect(repo.resetEmails, [demoEmail]);
    expect(find.textContaining('reset link is on its way'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
