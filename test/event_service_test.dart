import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sumeet/data/mock_data.dart';
import 'package:sumeet/models/event.dart';
import 'package:sumeet/models/event_report.dart';
import 'package:sumeet/services/event_repository.dart';
import 'package:sumeet/services/event_service.dart';

void main() {
  // Monday 16 Nov 2026, 12:00
  final now = DateTime(2026, 11, 16, 12);
  late EventService events;

  setUp(() async {
    events = EventService(
      repository: InMemoryEventRepository(initial: MockData.events(now)),
      clock: () => now,
    );
    await pumpEventQueue(); // let the first list arrive from the stream
  });

  tearDown(() => events.dispose());

  group('loading', () {
    test('starts loading, then has data', () async {
      final fresh = EventService(
        repository: InMemoryEventRepository(initial: MockData.events(now)),
        clock: () => now,
      );
      expect(fresh.isLoading, isTrue);
      await pumpEventQueue();
      expect(fresh.isLoading, isFalse);
      expect(fresh.loadError, isNull);
      expect(fresh.upcomingEvents, isNotEmpty);
      fresh.dispose();
    });

    test('a failing stream shows an error instead of crashing', () async {
      final failing = EventService(
        repository: _FailingRepository(),
        clock: () => now,
      );
      await pumpEventQueue();
      expect(failing.isLoading, isFalse);
      expect(failing.loadError, isNotNull);
      failing.dispose();
    });
  });

  group('queries', () {
    test('seed matches the wireframes for the demo user', () {
      expect(events.createdCount('u1'), 2);
      expect(events.joinedCount('u1'), 2);
      expect(events.eventById('e2')!.isFull, isTrue);
      expect(events.eventById('e1')!.capacityLabel, '3 / 6 joined');
    });

    test('upcoming events are sorted by date', () {
      final list = events.upcomingEvents;
      for (var i = 1; i < list.length; i++) {
        expect(list[i].dateTime.isBefore(list[i - 1].dateTime), isFalse);
      }
    });

    test('filters by category and date', () {
      expect(
        events.filteredEvents(category: EventCategory.study).map((e) => e.id),
        ['e2', 'e5'],
      );
      expect(events.filteredEvents(date: DateFilter.thisWeek).length, 4);
      expect(events.filteredEvents(date: DateFilter.today), isEmpty);
    });

    test('search matches title, location or description, ignoring case', () {
      List<String> ids(String q) =>
          events.filteredEvents(query: q).map((e) => e.id).toList();
      expect(ids('volleyBALL'), ['e3']);
      expect(ids('  catan '), ['e4']);
      expect(ids('university center'), ['e4']);
      expect(ids('no such event'), isEmpty);
    });
  });

  group('join / leave', () {
    test('join adds the user and updates the count', () async {
      expect(await events.joinEvent('e1', 'u4'), isNull);
      await pumpEventQueue();
      expect(events.eventById('e1')!.attendeeCount, 4);
      expect(
        await events.joinEvent('e1', 'u4'),
        'You already joined this event',
      );
    });

    test('cannot join a full event', () async {
      expect(await events.joinEvent('e2', 'u99'), 'This event is full');
    });

    test('leave removes the user', () async {
      expect(await events.leaveEvent('e3', 'u1'), isNull);
      await pumpEventQueue();
      expect(events.eventById('e3')!.isAttending('u1'), isFalse);
      expect(events.joinedCount('u1'), 1);
    });

    test('organizer cannot leave', () async {
      expect(await events.leaveEvent('e1', 'u1'), isNotNull);
    });

    test('listeners are notified when data changes', () async {
      var calls = 0;
      events.addListener(() => calls++);
      await events.joinEvent('e1', 'u4');
      await pumpEventQueue();
      expect(calls, greaterThan(0));
    });
  });

  group('create / edit / cancel', () {
    test('create saves the event with organizer as first attendee', () async {
      final error = await events.createEvent(
        organizerId: 'u2',
        title: '  Football 5v5 ',
        category: EventCategory.sports,
        dateTime: now.add(const Duration(days: 1)),
        location: 'Football Field',
        maxParticipants: 10,
      );
      expect(error, isNull);
      await pumpEventQueue();
      final created = events.createdEvents('u2');
      expect(created.length, 2);
      final e = created.firstWhere((e) => e.title == 'Football 5v5');
      expect(e.attendeeIds, ['u2']);
    });

    test('create rejects invalid data', () async {
      final error = await events.createEvent(
        organizerId: 'u2',
        title: 'Past',
        category: EventCategory.other,
        dateTime: now.subtract(const Duration(hours: 1)),
        location: 'FENS',
        maxParticipants: 5,
      );
      expect(error, isNotNull);
    });

    test('only organizer can edit; capacity >= attendees', () async {
      final e = events.eventById('e1')!;
      Future<String?> edit(String user, int max) => events.updateEvent(
        eventId: e.id,
        userId: user,
        title: 'Basketball 4v4',
        category: e.category,
        dateTime: e.dateTime,
        location: e.location,
        maxParticipants: max,
      );

      expect(await edit('u2', 8), 'Only the organizer can edit this event');
      expect(await edit('u1', 2), '3 people already joined');
      expect(await edit('u1', 8), isNull);
      await pumpEventQueue();
      expect(events.eventById('e1')!.title, 'Basketball 4v4');
      expect(events.eventById('e1')!.attendeeCount, 3);
    });

    test('cancel deletes the event; only organizer', () async {
      expect(await events.cancelEvent('e1', 'u2'), isNotNull);
      expect(await events.cancelEvent('e1', 'u1'), isNull);
      await pumpEventQueue();
      expect(events.eventById('e1'), isNull);
    });
  });

  test('report once per user', () async {
    expect(await events.reportEvent('e3', 'u1', ReportReason.spam), isNull);
    expect(
      await events.reportEvent('e3', 'u1', ReportReason.fake),
      'You already reported this event',
    );
  });

  group('Event.fromMap / toMap', () {
    test('round trip keeps every field', () {
      final e = MockData.events(now).first;
      final back = Event.fromMap(e.id, e.toMap());
      expect(back.title, e.title);
      expect(back.category, e.category);
      expect(back.dateTime, e.dateTime);
      expect(back.location, e.location);
      expect(back.maxParticipants, e.maxParticipants);
      expect(back.organizerId, e.organizerId);
      expect(back.attendeeIds, e.attendeeIds);
    });

    test('missing or wrong fields do not crash', () {
      final e = Event.fromMap('x', {
        'category': 'not-a-category',
        'maxParticipants': '7',
        'attendeeIds': ['a', 3, null, 'b'],
        'dateTime': Timestamp.fromDate(now),
      });
      expect(e.title, '');
      expect(e.category, EventCategory.other);
      expect(e.maxParticipants, 7);
      expect(e.attendeeIds, ['a', 'b']);
      expect(e.dateTime, now);

      final empty = Event.fromMap('y', null);
      expect(empty.attendeeIds, isEmpty);
      expect(empty.isPast, isTrue); // no date -> hidden from the feed
    });
  });
}

/// A data source that always fails, to test the error state.
class _FailingRepository extends InMemoryEventRepository {
  @override
  Stream<List<Event>> watchEvents() => Stream.error(Exception('network down'));
}
