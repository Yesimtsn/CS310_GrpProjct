import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

/// Thrown by an [AuthRepository] with a message that can be shown to the user.
class AuthActionException implements Exception {
  final String message;
  const AuthActionException(this.message);

  @override
  String toString() => message;
}

/// Accounts (Firebase Auth) and profiles (`users/{uid}` in Firestore).
/// Screens never use this directly: they go through [AuthService].
///
/// - [FirebaseAuthRepository] is used by the app.
/// - [InMemoryAuthRepository] is used by the tests.
abstract class AuthRepository {
  /// Uid of the signed-in account, or null. Emits once at start (the
  /// restored session, if any) and again on every sign in / sign out.
  Stream<String?> uidChanges();

  /// Uid of the account signed in right now, without waiting. On app start
  /// Firebase already knows about a saved session here.
  String? get currentUid;

  /// Returns the uid. Throws [AuthActionException] on failure.
  Future<String> signIn(String email, String password);

  /// Creates the account, signs it in and returns the uid.
  /// Throws [AuthActionException] on failure.
  Future<String> signUp(String email, String password);

  Future<void> signOut();

  Future<void> sendPasswordReset(String email);

  /// Reads `users/{uid}`, or null if it does not exist yet.
  Future<AppUser?> fetchProfile(String uid);

  /// Writes `users/{user.id}`.
  Future<void> saveProfile(AppUser user);

  /// All profiles, re-emitted on every change (for organizer and attendee
  /// names). Only works while signed in.
  Stream<List<AppUser>> watchProfiles();
}

// ---------------------------------------------------------------- Firebase

/// Firestore layout:
///   users/{uid}   -> AppUser.toMap() + createdAt
class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  @override
  Stream<String?> uidChanges() => _auth.authStateChanges().map((u) => u?.uid);

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  Future<String> signIn(String email, String password) => _guard(() async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return cred.user!.uid;
  });

  @override
  Future<String> signUp(String email, String password) => _guard(() async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return cred.user!.uid;
  });

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<AppUser?> fetchProfile(String uid) => _guard(() async {
    final snap = await _users.doc(uid).get();
    return snap.exists ? AppUser.fromMap(snap.id, snap.data()) : null;
  });

  @override
  Future<void> saveProfile(AppUser user) => _guard(
    () => _users.doc(user.id).set({
      ...user.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)),
  );

  @override
  Stream<List<AppUser>> watchProfiles() => _users.snapshots().map(
    (snapshot) => [
      for (final doc in snapshot.docs) AppUser.fromMap(doc.id, doc.data()),
    ],
  );

  /// Turns Firebase errors into messages a user can understand.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthActionException(messageForCode(e.code));
    } on FirebaseException catch (e) {
      throw AuthActionException(messageForCode(e.code));
    }
  }

  /// Firebase error code -> message. Public so it can be unit tested.
  static String messageForCode(String code) {
    switch (code) {
      // Newer Firebase versions return invalid-credential for both a wrong
      // password and an unknown email, so we can't tell them apart.
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Incorrect email or password';
      case 'email-already-in-use':
        return 'An account with this email already exists';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters';
      case 'invalid-email':
        return 'Enter a valid email address';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again';
      case 'network-request-failed':
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Can\'t reach the server. Check your connection and try again.';
      case 'permission-denied':
        return 'You don\'t have permission to do that.';
      default:
        return 'Something went wrong ($code). Please try again.';
    }
  }
}

// ---------------------------------------------------------------- in memory

/// Same behaviour as Firebase, kept in maps. Used by the tests so they run
/// without Firebase. Starts with no accounts; tests add their own.
class InMemoryAuthRepository implements AuthRepository {
  final Map<String, AppUser> _profiles = {};
  final Map<String, String> _passwords = {}; // email -> password
  final Map<String, String> _uids = {}; // email -> uid
  final _uidChanges = StreamController<String?>.broadcast();
  final _profileChanges = StreamController<List<AppUser>>.broadcast();
  String? _currentUid;
  int _nextId = 100;

  /// Emails that were sent a reset link, for tests.
  final List<String> resetEmails = [];

  /// Adds an account with its profile (test setup). Does not sign in.
  void addAccount(AppUser user, String password) {
    _profiles[user.id] = user;
    _passwords[user.email] = password;
    _uids[user.email] = user.id;
  }

  @override
  Stream<String?> uidChanges() async* {
    yield _currentUid;
    yield* _uidChanges.stream;
  }

  @override
  String? get currentUid => _currentUid;

  void _setUid(String? uid) {
    _currentUid = uid;
    _uidChanges.add(uid);
  }

  @override
  Future<String> signIn(String email, String password) async {
    if (_passwords[email] != password) {
      throw const AuthActionException('Incorrect email or password');
    }
    final uid = _uids[email]!;
    _setUid(uid);
    return uid;
  }

  @override
  Future<String> signUp(String email, String password) async {
    if (_passwords.containsKey(email)) {
      throw const AuthActionException(
        'An account with this email already exists',
      );
    }
    final uid = 'uid${_nextId++}';
    _passwords[email] = password;
    _uids[email] = uid;
    _setUid(uid);
    return uid;
  }

  @override
  Future<void> signOut() async => _setUid(null);

  @override
  Future<void> sendPasswordReset(String email) async {
    // Like Firebase (with email enumeration protection on), unknown emails
    // succeed too, so nobody can probe which emails have accounts.
    if (_passwords.containsKey(email)) resetEmails.add(email);
  }

  @override
  Future<AppUser?> fetchProfile(String uid) async => _profiles[uid];

  @override
  Future<void> saveProfile(AppUser user) async {
    _profiles[user.id] = user;
    _profileChanges.add(_profiles.values.toList());
  }

  @override
  Stream<List<AppUser>> watchProfiles() async* {
    yield _profiles.values.toList();
    yield* _profileChanges.stream;
  }
}
