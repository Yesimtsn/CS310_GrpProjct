import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/event.dart';
import '../models/event_report.dart';

/// Thrown by a repository with a message that can be shown to the user.
class EventActionException implements Exception {
  final String message;
  const EventActionException(this.message);

  @override
  String toString() => message;
}

/// Where events are stored. Screens never use this directly: they go
/// through [EventService], which keeps the loaded list and the rules.
///
/// - [FirestoreEventRepository] is used by the app.
/// - [InMemoryEventRepository] is used by the tests.
abstract class EventRepository {
  /// All events, re-emitted whenever any event changes.
  Stream<List<Event>> watchEvents();

  /// Saves a new event and returns its generated id.
  Future<String> createEvent(Event event);

  /// Saves the editable fields (title, category, date, location, capacity,
  /// description). Attendees are not touched, so a join at the same moment
  /// is not lost.
  Future<void> updateEvent(Event event);

  Future<void> deleteEvent(String eventId);

  /// Adds [userId] to the attendees. Throws [EventActionException] if the
  /// event is full, already joined or gone.
  Future<void> joinEvent(String eventId, String userId);

  Future<void> leaveEvent(String eventId, String userId);

  /// Throws [EventActionException] if this user already reported the event.
  Future<void> addReport(EventReport report);
}

// ---------------------------------------------------------------- Firestore

/// Firestore layout:
///   events/{eventId}               -> Event.toMap() + createdAt
///   reports/{eventId_reporterId}   -> EventReport.toMap()
class FirestoreEventRepository implements EventRepository {
  final FirebaseFirestore _db;

  FirestoreEventRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _events =>
      _db.collection('events');
  CollectionReference<Map<String, dynamic>> get _reports =>
      _db.collection('reports');

  @override
  Stream<List<Event>> watchEvents() {
    return _events.orderBy('dateTime').snapshots().map((snapshot) {
      final list = <Event>[];
      for (final doc in snapshot.docs) {
        // fromMap never throws on bad fields, but skip a broken document
        // anyway rather than losing the whole list.
        try {
          list.add(Event.fromMap(doc.id, doc.data()));
        } catch (_) {}
      }
      return list;
    });
  }

  @override
  Future<String> createEvent(Event event) => _guard(() async {
    final doc = _events.doc(); // Firestore generates the id
    await doc.set({
      ...event.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  });

  @override
  Future<void> updateEvent(Event event) => _guard(() async {
    final data = event.toMap()
      ..remove('attendeeIds')
      ..remove('organizerId')
      ..remove('imageUrl');
    await _events.doc(event.id).update(data);
  });

  @override
  Future<void> deleteEvent(String eventId) =>
      _guard(() => _events.doc(eventId).delete());

  @override
  Future<void> joinEvent(String eventId, String userId) => _guard(() async {
    final ref = _events.doc(eventId);
    // Transaction: two people can't take the last spot at the same time.
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw const EventActionException('Event not found');
      final event = Event.fromMap(snap.id, snap.data());
      if (event.isAttending(userId)) {
        throw const EventActionException('You already joined this event');
      }
      if (event.isFull) throw const EventActionException('This event is full');
      tx.update(ref, {
        'attendeeIds': FieldValue.arrayUnion([userId]),
      });
    });
  });

  @override
  Future<void> leaveEvent(String eventId, String userId) => _guard(
    () => _events.doc(eventId).update({
      'attendeeIds': FieldValue.arrayRemove([userId]),
    }),
  );

  @override
  Future<void> addReport(EventReport report) => _guard(() async {
    final ref = _reports.doc(report.docId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) {
        throw const EventActionException('You already reported this event');
      }
      tx.set(ref, report.toMap());
    });
  });

  /// Turns Firebase errors into messages a user can understand.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on EventActionException {
      rethrow;
    } on FirebaseException catch (e) {
      switch (e.code) {
        case 'permission-denied':
          throw const EventActionException(
            'You don\'t have permission to do that.',
          );
        case 'not-found':
          throw const EventActionException('Event not found');
        case 'unavailable':
        case 'deadline-exceeded':
          throw const EventActionException(
            'Can\'t reach the server. Check your connection and try again.',
          );
        default:
          throw EventActionException(
            'Something went wrong (${e.code}). Please try again.',
          );
      }
    }
  }
}

// ---------------------------------------------------------------- in memory

/// Same behaviour as Firestore, kept in a list. Used by the tests so they
/// run without Firebase.
class InMemoryEventRepository implements EventRepository {
  final List<Event> _events;
  final Set<String> _reportIds = {};
  final _changes = StreamController<List<Event>>.broadcast();
  int _nextId = 100;

  InMemoryEventRepository({List<Event> initial = const []})
    : _events = [...initial];

  List<Event> get _sorted =>
      [..._events]..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  void _emit() => _changes.add(_sorted);

  @override
  Stream<List<Event>> watchEvents() async* {
    yield _sorted;
    yield* _changes.stream;
  }

  @override
  Future<String> createEvent(Event event) async {
    final id = 'e${_nextId++}';
    _events.add(Event.fromMap(id, event.toMap()));
    _emit();
    return id;
  }

  @override
  Future<void> updateEvent(Event event) async {
    final i = _indexOf(event.id);
    final old = _events[i];
    _events[i] = old.copyWith(
      title: event.title,
      category: event.category,
      dateTime: event.dateTime,
      location: event.location,
      maxParticipants: event.maxParticipants,
      description: event.description,
    );
    _emit();
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    _events.removeWhere((e) => e.id == eventId);
    _emit();
  }

  @override
  Future<void> joinEvent(String eventId, String userId) async {
    final i = _indexOf(eventId);
    final e = _events[i];
    if (e.isAttending(userId)) {
      throw const EventActionException('You already joined this event');
    }
    if (e.isFull) throw const EventActionException('This event is full');
    _events[i] = e.copyWith(attendeeIds: [...e.attendeeIds, userId]);
    _emit();
  }

  @override
  Future<void> leaveEvent(String eventId, String userId) async {
    final i = _indexOf(eventId);
    final e = _events[i];
    _events[i] = e.copyWith(
      attendeeIds: e.attendeeIds.where((id) => id != userId).toList(),
    );
    _emit();
  }

  @override
  Future<void> addReport(EventReport report) async {
    if (!_reportIds.add(report.docId)) {
      throw const EventActionException('You already reported this event');
    }
  }

  int _indexOf(String id) {
    final i = _events.indexWhere((e) => e.id == id);
    if (i == -1) throw const EventActionException('Event not found');
    return i;
  }
}
