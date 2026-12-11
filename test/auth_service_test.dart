import 'package:flutter_test/flutter_test.dart';
import 'package:sumeet/data/mock_data.dart';
import 'package:sumeet/services/auth_repository.dart';
import 'package:sumeet/services/auth_service.dart';

void main() {
  late InMemoryAuthRepository repo;
  late AuthService auth;

  setUp(() async {
    repo = InMemoryAuthRepository();
    for (final u in MockData.users) {
      repo.addAccount(u, MockData.passwords[u.email]!);
    }
    auth = AuthService(repository: repo);
    await pumpEventQueue(); // first uid event: nobody signed in
  });

  tearDown(() => auth.dispose());

  test('starts logged out once the session check is done', () {
    expect(auth.isInitializing, isFalse);
    expect(auth.isLoggedIn, isFalse);
  });

  test('demo user can log in and out', () async {
    expect(await auth.login(MockData.demoEmail, MockData.demoPassword), isNull);
    expect(auth.currentUser?.fullName, 'Demo Student');
    await auth.logout();
    expect(auth.isLoggedIn, isFalse);
  });

  test('wrong password is rejected', () async {
    expect(
      await auth.login(MockData.demoEmail, 'wrongpass'),
      'Incorrect email or password',
    );
    expect(auth.isLoggedIn, isFalse);
  });

  test('non-university email is rejected', () async {
    expect(
      await auth.login('demo@gmail.com', 'demo123'),
      'Use your @sabanciuniv.edu email',
    );
  });

  test('sign up saves the profile under the uid and logs in', () async {
    final err = await auth.signUp(
      fullName: 'Kaan Test',
      email: 'Kaan.Test@sabanciuniv.edu',
      department: 'CS',
      password: 'secret1',
    );
    expect(err, isNull);
    final me = auth.currentUser!;
    expect(me.email, 'kaan.test@sabanciuniv.edu');
    expect((await repo.fetchProfile(me.id))?.fullName, 'Kaan Test');

    await auth.logout();
    expect(await auth.login('kaan.test@sabanciuniv.edu', 'secret1'), isNull);
    expect(auth.currentUser?.department, 'CS');
  });

  test('duplicate email cannot sign up', () async {
    final err = await auth.signUp(
      fullName: 'Someone',
      email: MockData.demoEmail,
      department: 'CS',
      password: 'secret1',
    );
    expect(err, 'An account with this email already exists');
    expect(auth.isLoggedIn, isFalse);
  });

  test('a restored session loads the profile (app restart)', () async {
    await auth.login(MockData.demoEmail, MockData.demoPassword);
    // New service on the same repository = app restarted, still signed in.
    final restarted = AuthService(repository: repo);
    expect(restarted.isInitializing, isTrue);
    await pumpEventQueue();
    expect(restarted.isInitializing, isFalse);
    expect(restarted.currentUser?.fullName, 'Demo Student');
    restarted.dispose();
  });

  test('organizer and attendee names come from profiles', () async {
    await auth.login(MockData.demoEmail, MockData.demoPassword);
    await pumpEventQueue();
    expect(auth.userById('u2')?.shortName, 'Ayşe Y.');
    expect(auth.usersByIds(['u3', 'missing']).map((u) => u.id), ['u3']);
  });

  test('names are cleared on logout', () async {
    await auth.login(MockData.demoEmail, MockData.demoPassword);
    await pumpEventQueue();
    await auth.logout();
    expect(auth.userById('u2'), isNull);
  });

  test('profile edits are saved to users/{uid}', () async {
    await auth.login(MockData.demoEmail, MockData.demoPassword);
    expect(
      await auth.updateProfile(fullName: 'Demo Renamed', department: 'Math'),
      isNull,
    );
    expect(auth.currentUser?.fullName, 'Demo Renamed');
    expect((await repo.fetchProfile('u1'))?.department, 'Math');
    expect(
      await auth.updateProfile(fullName: '', department: 'Math'),
      'Full name is required',
    );
  });

  test('password reset email', () async {
    expect(
      await auth.sendPasswordReset('bad'),
      'Use your @sabanciuniv.edu email',
    );
    expect(await auth.sendPasswordReset(' Demo@sabanciuniv.edu '), isNull);
    expect(repo.resetEmails, [MockData.demoEmail]);
  });

  group('Firebase error messages', () {
    String msg(String code) => FirebaseAuthRepository.messageForCode(code);

    test('wrong password / unknown account', () {
      expect(msg('wrong-password'), 'Incorrect email or password');
      expect(msg('user-not-found'), 'Incorrect email or password');
      expect(msg('invalid-credential'), 'Incorrect email or password');
    });

    test('email in use and weak password', () {
      expect(
        msg('email-already-in-use'),
        'An account with this email already exists',
      );
      expect(msg('weak-password'), contains('too weak'));
    });

    test('unknown codes still give a message', () {
      expect(msg('something-new'), contains('something-new'));
    });
  });
}
