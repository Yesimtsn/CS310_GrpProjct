import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/event.dart';
import 'event_repository.dart' show EventActionException;
import 'saved_events_repository.dart';

/// The signed-in user's saved (bookmarked) events.
/// Owner: Yeşim Tosun
///
/// Data flow: Firestore users/{uid}/saved -> [SavedEventsRepository]
/// -> this service (set of saved ids) -> Event Detail star and the
/// My Events "Saved" tab, which rebuild on every change.
///
/// main.dart connects it to [AuthService] with a ProxyProvider, so
/// [setUser] is called whenever someone logs in or out and each user only
/// ever sees their own saved list.
class SavedEventsService extends ChangeNotifier {
  static const requestTimeout = Duration(seconds: 10);

  final SavedEventsRepository _repo;
  StreamSubscription<Set<String>>? _subscription;

  String? _userId;
  Set<String> _savedIds = {};
  bool _isLoading = false;
  String? _loadError;

  SavedEventsService({required SavedEventsRepository repository})
    : _repo = repository;

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;
  Set<String> get savedIds => Set.unmodifiable(_savedIds);

  bool isSaved(String eventId) => _savedIds.contains(eventId);

  /// Saved events that still exist and are upcoming, soonest first.
  /// Events that were cancelled since are skipped.
  List<Event> savedEvents(List<Event> upcomingEvents) =>
      upcomingEvents.where((e) => _savedIds.contains(e.id)).toList();

  /// Starts following a user's saved list (null = logged out).
  /// Called from a ProxyProvider during build, so it must not call
  /// notifyListeners itself; the stream notifies when data arrives.
  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _subscription?.cancel();
    _subscription = null;
    _savedIds = {};
    _loadError = null;

    if (userId == null) {
      _isLoading = false;
      return;
    }
    _isLoading = true;
    _listen(userId);
  }

  void _listen(String userId) {
    _subscription = _repo
        .watchSavedIds(userId)
        .listen(
          (ids) {
            _savedIds = ids;
            _isLoading = false;
            _loadError = null;
            notifyListeners();
          },
          onError: (Object error, StackTrace _) {
            _isLoading = false;
            _loadError =
                'Could not load saved events. Check your connection and try again.';
            notifyListeners();
          },
        );
  }

  void retry() {
    final userId = _userId;
    if (userId == null) return;
    _subscription?.cancel();
    _isLoading = true;
    _loadError = null;
    notifyListeners();
    _listen(userId);
  }

  /// Saves or un-saves [eventId]. Returns null on success, otherwise a
  /// message for a SnackBar.
  Future<String?> toggle(String eventId) async {
    final userId = _userId;
    if (userId == null) return 'Log in to save events';
    try {
      if (isSaved(eventId)) {
        await _repo.unsave(userId, eventId).timeout(requestTimeout);
      } else {
        await _repo.save(userId, eventId).timeout(requestTimeout);
      }
      return null;
    } on EventActionException catch (e) {
      return e.message;
    } on TimeoutException {
      return 'The server is taking too long. Please try again.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
