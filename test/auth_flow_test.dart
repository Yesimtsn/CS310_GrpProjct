import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sumeet/data/mock_data.dart';
import 'package:sumeet/main.dart';
import 'package:sumeet/services/auth_repository.dart';

InMemoryAuthRepository _accounts() {
  final repo = InMemoryAuthRepository();
  for (final u in MockData.users) {
    repo.addAccount(u, MockData.passwords[u.email]!);
  }
  return repo;
}

void main() {
  testWidgets('a saved session opens Home without logging in', (tester) async {
    final repo = _accounts();
    await repo.signIn(MockData.demoEmail, MockData.demoPassword);

    await tester.pumpWidget(SuMeetApp(authRepository: repo));
    // Spinner while the profile loads, then Home.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Welcome to SuMeet'), findsNothing);
  });

  testWidgets('logout goes to Login and back cannot reach Home', (
    tester,
  ) async {
    final repo = _accounts();
    await repo.signIn(MockData.demoEmail, MockData.demoPassword);
    await tester.pumpWidget(SuMeetApp(authRepository: repo));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();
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
    await tester.pumpWidget(SuMeetApp(authRepository: _accounts()));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'University email'),
      MockData.demoEmail,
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
}
