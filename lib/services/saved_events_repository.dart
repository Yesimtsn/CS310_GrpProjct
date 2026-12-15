import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'event_repository.dart' show EventActionException;

/// Where each user's saved (bookmarked) event ids are stored.
///
/// Firestore layout (user-specific data, keyed by the user's id):
///   users/{userId}/saved/{eventId}  -> { eventId, savedAt }
abstract class SavedEventsRepository {
  /// The user's saved event ids, re-emitted on every change.
  Stream<Set<String>> watchSavedIds(String userId);

  Future<void> save(String userId, String eventId);

  Future<void> unsave(String userId, String eventId);
}

class FirestoreSavedEventsRepository implements SavedEventsRepository {
  final FirebaseFirestore _db;

  FirestoreSavedEventsRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _saved(String userId) =>
      _db.collection('users').doc(userId).collection('saved');

  @override
  Stream<Set<String>> watchSavedIds(String userId) =>
      _saved(userId).snapshots().map((s) => s.docs.map((d) => d.id).toSet());

  @override
  Future<void> save(String userId, String eventId) => _guard(
    () =>
        _saved(userId)
            .doc(eventId)
            .set({'eventId': eventId, 'savedAt': FieldValue.serverTimestamp()}),
  );

  @override
  Future<void> unsave(String userId, String eventId) =>
      _guard(() => _saved(userId).doc(eventId).delete());

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const EventActionException(
          'You don\'t have permission to do that.',
        );
      }
      if (e.code == 'unavailable') {
        throw const EventActionException(
          'Can\'t reach the server. Check your connection and try again.',
        );
      }
      throw EventActionException(
        'Something went wrong (${e.code}). Please try again.',
      );
    }
  }
}

/// Same behaviour in memory, for the tests.
class InMemorySavedEventsRepository implements SavedEventsRepository {
  final Map<String, Set<String>> _byUser = {};
  final _changes = StreamController<String>.broadcast();

  Set<String> _idsOf(String userId) => {...?_byUser[userId]};

  @override
  Stream<Set<String>> watchSavedIds(String userId) async* {
    yield _idsOf(userId);
    yield* _changes.stream
        .where((changedUser) => changedUser == userId)
        .map((_) => _idsOf(userId));
  }

  @override
  Future<void> save(String userId, String eventId) async {
    _byUser.putIfAbsent(userId, () => {}).add(eventId);
    _changes.add(userId);
  }

  @override
  Future<void> unsave(String userId, String eventId) async {
    _byUser[userId]?.remove(eventId);
    _changes.add(userId);
  }
}
