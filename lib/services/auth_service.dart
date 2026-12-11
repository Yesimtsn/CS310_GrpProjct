import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../utils/validators.dart';
import 'auth_repository.dart';

/// The signed-in user and every user profile the screens need.
///
/// Data flow:
///   Firebase Auth -> [AuthRepository.uidChanges] -> this service loads
///   `users/{uid}` into [currentUser] -> screens read it with
///   `context.watch<AuthService>()` and rebuild on every change.
///   `users` collection -> [AuthRepository.watchProfiles] -> [userById] /
///   [usersByIds] for organizer and attendee names.
///
/// Firebase keeps the session on the device, so after an app restart
/// [uidChanges] reports the same uid and the user stays signed in.
/// [isInitializing] is true until that first answer arrives.
///
/// Actions return `Future<String?>`: null on success, otherwise a message
/// for a SnackBar.
class AuthService extends ChangeNotifier {
  /// Slow requests give up after this, so the UI never waits forever.
  static const requestTimeout = Duration(seconds: 15);
  static const _timeoutMessage =
      'The server is taking too long. Check your connection and try again.';

  final AuthRepository _repo;
  StreamSubscription<String?>? _uidSubscription;
  StreamSubscription<List<AppUser>>? _profilesSubscription;

  final Map<String, AppUser> _usersById = {};
  AppUser? _currentUser;
  late bool _isInitializing;

  /// True while [login] / [signUp] run. They set the user themselves, so
  /// uid events in that window are ignored (the profile may not exist yet).
  bool _busy = false;

  AuthService({required AuthRepository repository}) : _repo = repository {
    // Nobody signed in: show Login right away. Otherwise wait for the
    // profile before showing Home.
    _isInitializing = _repo.currentUid != null;
    _uidSubscription = _repo.uidChanges().listen(
      _onUid,
      onError: (Object _, StackTrace _) => _finishInit(),
    );
  }

  // ----------------------------------------------------------------- state

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  /// True while a restored session's profile loads (app start).
  bool get isInitializing => _isInitializing;

  /// Look up any user, e.g. to show attendee or organizer names.
  AppUser? userById(String id) => _usersById[id];

  List<AppUser> usersByIds(Iterable<String> ids) =>
      ids.map((id) => _usersById[id]).whereType<AppUser>().toList();

  Future<void> _onUid(String? uid) async {
    if (_busy) return;
    if (uid == null) {
      if (_currentUser != null) _clearUser();
    } else if (_currentUser?.id != uid) {
      // Session restored after a restart (or signed in elsewhere).
      AppUser? profile;
      try {
        profile = await _repo.fetchProfile(uid).timeout(requestTimeout);
      } catch (_) {
        // Offline: keep the user signed in; the profiles stream fills in
        // the name once Firestore answers.
      }
      _setUser(profile ?? _placeholder(uid, ''));
    }
    _finishInit();
  }

  void _finishInit() {
    _isInitializing = false;
    notifyListeners();
  }

  AppUser _placeholder(String uid, String email) =>
      AppUser(id: uid, fullName: '', email: email, department: '');

  void _setUser(AppUser user) {
    _currentUser = user;
    _usersById[user.id] = user;
    _profilesSubscription ??= _repo.watchProfiles().listen(
      _onProfiles,
      onError: (Object _, StackTrace _) {}, // names fall back to "Unknown"
    );
  }

  void _onProfiles(List<AppUser> profiles) {
    for (final p in profiles) {
      _usersById[p.id] = p;
    }
    final me = _currentUser;
    if (me != null && _usersById[me.id] != null) {
      _currentUser = _usersById[me.id];
    }
    notifyListeners();
  }

  void _clearUser() {
    _profilesSubscription?.cancel();
    _profilesSubscription = null;
    _usersById.clear();
    _currentUser = null;
  }

  // --------------------------------------------------------------- actions

  /// Returns null on success, otherwise an error message to show the user.
  Future<String?> login(String email, String password) async {
    final e = email.trim().toLowerCase();
    final formError =
        Validators.universityEmail(e) ?? Validators.password(password);
    if (formError != null) return formError;

    _busy = true;
    try {
      final uid = await _repo.signIn(e, password).timeout(requestTimeout);
      AppUser? profile;
      try {
        profile = await _repo.fetchProfile(uid).timeout(requestTimeout);
      } on TimeoutException {
        // Signed in but Firestore is slow: the profiles stream fills it in.
      }
      _setUser(profile ?? _placeholder(uid, e));
      _isInitializing = false;
      notifyListeners();
      return null;
    } on AuthActionException catch (x) {
      return x.message;
    } on TimeoutException {
      return _timeoutMessage;
    } finally {
      _busy = false;
    }
  }

  /// Creates the account, saves the profile to `users/{uid}` and logs the
  /// user in. Returns null on success, otherwise an error message.
  Future<String?> signUp({
    required String fullName,
    required String email,
    required String department,
    required String password,
  }) async {
    final e = email.trim().toLowerCase();
    final formError =
        Validators.fullName(fullName) ??
        Validators.universityEmail(e) ??
        Validators.department(department) ??
        Validators.password(password);
    if (formError != null) return formError;

    _busy = true;
    try {
      final uid = await _repo.signUp(e, password).timeout(requestTimeout);
      final user = AppUser(
        id: uid,
        fullName: fullName.trim(),
        email: e,
        department: department.trim(),
      );
      try {
        await _repo.saveProfile(user).timeout(requestTimeout);
      } on TimeoutException {
        // Firestore keeps the write and sends it when back online.
      } on AuthActionException catch (x) {
        await _repo.signOut();
        return x.message;
      }
      _setUser(user);
      _isInitializing = false;
      notifyListeners();
      return null;
    } on AuthActionException catch (x) {
      return x.message;
    } on TimeoutException {
      return _timeoutMessage;
    } finally {
      _busy = false;
    }
  }

  /// Signs out. The UI switches to logged-out right away; screens then go
  /// to `AppRoutes.login` and clear the back stack.
  Future<void> logout() async {
    _clearUser();
    notifyListeners();
    await _repo.signOut();
  }

  /// Sends a password reset link. Returns null on success, otherwise an
  /// error message. For privacy it also succeeds for unknown emails.
  Future<String?> sendPasswordReset(String email) async {
    final e = email.trim().toLowerCase();
    final formError = Validators.universityEmail(e);
    if (formError != null) return formError;
    try {
      await _repo.sendPasswordReset(e).timeout(requestTimeout);
      return null;
    } on AuthActionException catch (x) {
      return x.message;
    } on TimeoutException {
      return _timeoutMessage;
    }
  }

  /// Updates the signed-in user's name and department in `users/{uid}`.
  /// Returns null on success, otherwise an error message.
  Future<String?> updateProfile({
    required String fullName,
    required String department,
  }) async {
    final me = _currentUser;
    if (me == null) return 'You are not logged in';
    final formError =
        Validators.fullName(fullName) ?? Validators.department(department);
    if (formError != null) return formError;

    final updated = me.copyWith(
      fullName: fullName.trim(),
      department: department.trim(),
    );
    try {
      await _repo.saveProfile(updated).timeout(requestTimeout);
    } on AuthActionException catch (x) {
      return x.message;
    } on TimeoutException {
      return _timeoutMessage;
    }
    if (_currentUser?.id == updated.id) {
      _currentUser = updated;
      _usersById[updated.id] = updated;
      notifyListeners();
    }
    return null;
  }

  @override
  void dispose() {
    _uidSubscription?.cancel();
    _profilesSubscription?.cancel();
    super.dispose();
  }
}
