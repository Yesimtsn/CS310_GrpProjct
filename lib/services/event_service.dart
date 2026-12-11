import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/event.dart';
import '../models/event_report.dart';
import '../utils/validators.dart';
import 'event_repository.dart';

/// Date chips on Home.
enum DateFilter {
  any('Any date'),
  today('Today'),
  thisWeek('This week');

  final String label;
  const DateFilter(this.label);
}

/// All event data and rules (join, leave, create, edit, cancel, report).
///
/// Data flow: Firestore -> [EventRepository.watchEvents] (stream of
/// [Event] models) -> this service keeps the latest list -> screens read it
/// with `context.watch<EventService>()` and rebuild on every change.
///
/// Actions return `Future<String?>`: null on success, otherwise a message
/// for a SnackBar. Rules are checked here first (instant feedback), and the
/// repository checks the ones that matter for races again (joining a full
/// event, reporting twice).
class EventService extends ChangeNotifier {
  /// Slow requests give up after this, so the UI never waits forever.
  static const requestTimeout = Duration(seconds: 10);

  final EventRepository _repo;
  final DateTime Function() _clock;
  StreamSubscription<List<Event>>? _subscription;

  List<Event> _events = [];
  bool _isLoading = true;
  String? _loadError;

  /// [clock] is injectable for tests.
  EventService({
    required EventRepository repository,
    DateTime Function()? clock,
  }) : _repo = repository,
       _clock = clock ?? DateTime.now {
    _listen();
  }

  // ----------------------------------------------------------------- state

  /// True until the first list arrives from the data source.
  bool get isLoading => _isLoading;

  /// Set when loading failed; screens show it with a Retry button.
  String? get loadError => _loadError;

  void _listen() {
    _subscription?.cancel();
    _subscription = _repo.watchEvents().listen(
      (events) {
        _events = events;
        _isLoading = false;
        _loadError = null;
        notifyListeners();
      },
      onError: (Object error, StackTrace _) {
        _isLoading = false;
        _loadError =
            'Could not load events. Check your connection and try again.';
        notifyListeners();
      },
    );
  }

  /// Called by the Retry button on error screens.
  void retry() {
    _isLoading = true;
    _loadError = null;
    notifyListeners();
    _listen();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------- queries

  /// Upcoming events, soonest first.
  List<Event> get upcomingEvents {
    final now = _clock();
    return _events.where((e) => !e.dateTime.isBefore(now)).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  Event? eventById(String id) {
    for (final e in _events) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Home feed. [category] null means "All".
  /// "This week" means today plus the next 7 days.
  /// [query] is the search bar text: matches title, location or description,
  /// ignoring case; empty means no search.
  List<Event> filteredEvents({
    EventCategory? category,
    DateFilter date = DateFilter.any,
    String query = '',
  }) {
    final now = _clock();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = startOfToday.add(const Duration(days: 1));
    final endOfWeek = startOfToday.add(const Duration(days: 8));
    final q = query.trim().toLowerCase();

    return upcomingEvents.where((e) {
      if (category != null && e.category != category) return false;
      if (q.isNotEmpty && !_matches(e, q)) return false;
      switch (date) {
        case DateFilter.any:
          return true;
        case DateFilter.today:
          return e.dateTime.isBefore(endOfToday);
        case DateFilter.thisWeek:
          return e.dateTime.isBefore(endOfWeek);
      }
    }).toList();
  }

  /// My Events > Joined: attending but not organizing.
  List<Event> joinedEvents(String userId) => upcomingEvents
      .where((e) => e.isAttending(userId) && !e.isOrganizer(userId))
      .toList();

  /// My Events > Created.
  List<Event> createdEvents(String userId) =>
      upcomingEvents.where((e) => e.isOrganizer(userId)).toList();

  /// Profile counters.
  int createdCount(String userId) => createdEvents(userId).length;
  int joinedCount(String userId) => joinedEvents(userId).length;

  // -------------------------------------------------------------- mutations

  /// Creates an event with the organizer as its first attendee.
  Future<String?> createEvent({
    required String organizerId,
    required String title,
    required EventCategory category,
    required DateTime dateTime,
    required String location,
    required int maxParticipants,
    String description = '',
    String? imageUrl,
  }) {
    final error = _validateEventData(
      title: title,
      dateTime: dateTime,
      location: location,
      maxParticipants: maxParticipants,
      description: description,
    );
    if (error != null) return Future.value(error);

    final event = Event(
      id: '', // Firestore assigns the real id
      title: title.trim(),
      category: category,
      dateTime: dateTime,
      location: location,
      maxParticipants: maxParticipants,
      description: description.trim(),
      organizerId: organizerId,
      attendeeIds: [organizerId],
      imageUrl: imageUrl,
    );
    return _run(() => _repo.createEvent(event));
  }

  /// Only the organizer can edit. Capacity can't drop below current attendees.
  Future<String?> updateEvent({
    required String eventId,
    required String userId,
    required String title,
    required EventCategory category,
    required DateTime dateTime,
    required String location,
    required int maxParticipants,
    String description = '',
  }) {
    final event = eventById(eventId);
    if (event == null) return Future.value('Event not found');
    if (!event.isOrganizer(userId)) {
      return Future.value('Only the organizer can edit this event');
    }
    final error = _validateEventData(
      title: title,
      dateTime: dateTime,
      location: location,
      maxParticipants: maxParticipants,
      description: description,
      currentAttendees: event.attendeeCount,
    );
    if (error != null) return Future.value(error);

    return _run(
      () => _repo.updateEvent(
        event.copyWith(
          title: title.trim(),
          category: category,
          dateTime: dateTime,
          location: location,
          maxParticipants: maxParticipants,
          description: description.trim(),
        ),
      ),
    );
  }

  /// Organizer cancels: the event is deleted for everyone.
  Future<String?> cancelEvent(String eventId, String userId) {
    final event = eventById(eventId);
    if (event == null) return Future.value('Event not found');
    if (!event.isOrganizer(userId)) {
      return Future.value('Only the organizer can cancel this event');
    }
    return _run(() => _repo.deleteEvent(eventId));
  }

  Future<String?> joinEvent(String eventId, String userId) {
    final event = eventById(eventId);
    if (event == null) return Future.value('Event not found');
    if (event.isAttending(userId)) {
      return Future.value('You already joined this event');
    }
    if (event.dateTime.isBefore(_clock())) {
      return Future.value('This event has already started');
    }
    if (event.isFull) return Future.value('This event is full');
    return _run(() => _repo.joinEvent(eventId, userId));
  }

  Future<String?> leaveEvent(String eventId, String userId) {
    final event = eventById(eventId);
    if (event == null) return Future.value('Event not found');
    if (event.isOrganizer(userId)) {
      return Future.value('Organizers can\'t leave; cancel the event instead');
    }
    if (!event.isAttending(userId)) {
      return Future.value('You are not in this event');
    }
    return _run(() => _repo.leaveEvent(eventId, userId));
  }

  Future<String?> reportEvent(
    String eventId,
    String userId,
    ReportReason reason,
  ) {
    if (eventById(eventId) == null) return Future.value('Event not found');
    return _run(
      () => _repo.addReport(
        EventReport(
          eventId: eventId,
          reporterId: userId,
          reason: reason,
          createdAt: _clock(),
        ),
      ),
    );
  }

  /// Runs a repository call: null on success, otherwise a user message.
  /// The screens update from the stream, not from here.
  Future<String?> _run(Future<void> Function() action) async {
    try {
      await action().timeout(requestTimeout);
      return null;
    } on EventActionException catch (e) {
      return e.message;
    } on TimeoutException {
      return 'The server is taking too long. Please try again.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  // ---------------------------------------------------------------- helpers

  /// [q] is already trimmed and lower-case.
  bool _matches(Event e, String q) =>
      e.title.toLowerCase().contains(q) ||
      e.location.toLowerCase().contains(q) ||
      e.description.toLowerCase().contains(q);

  /// Same rules as the form; null when the data is valid.
  String? _validateEventData({
    required String title,
    required DateTime dateTime,
    required String location,
    required int maxParticipants,
    required String description,
    int currentAttendees = 0,
  }) {
    final String? error =
        Validators.eventTitle(title) ??
        Validators.eventDateTime(dateTime, now: _clock()) ??
        Validators.requiredChoice(location, 'Location') ??
        Validators.maxParticipantsField(
          '$maxParticipants',
          currentAttendees: currentAttendees,
        ) ??
        Validators.description(description);
    return error;
  }
}
