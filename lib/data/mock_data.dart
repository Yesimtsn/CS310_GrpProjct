import '../models/event.dart';

/// In-memory seed events for the widget and unit tests (the app itself
/// reads events from Firestore). Organizer and attendee ids match the test
/// accounts in `test/support/test_accounts.dart`.
class MockData {
  /// Dates are relative to [now] so the seed events always stay upcoming.
  static List<Event> events([DateTime? now]) {
    final base = now ?? DateTime.now();
    DateTime at(int daysFromNow, int hour) {
      final d = base.add(Duration(days: daysFromNow));
      return DateTime(d.year, d.month, d.day, hour);
    }

    return [
      Event(
        id: 'e1',
        title: 'Basketball 3v3',
        category: EventCategory.sports,
        dateTime: at(1, 18),
        location: 'Sports Center Basketball Court',
        maxParticipants: 6,
        description: 'Casual 3v3 game, all levels welcome.',
        organizerId: 'u1',
        attendeeIds: ['u1', 'u2', 'u3'],
      ),
      Event(
        id: 'e2',
        title: 'Study session: CS310',
        category: EventCategory.study,
        dateTime: at(2, 14),
        location: 'Library Room',
        maxParticipants: 5,
        description:
            'Going over Flutter layouts and state before the project deadline.',
        organizerId: 'u2',
        attendeeIds: ['u2', 'u1', 'u3', 'u4', 'u5'],
      ),
      Event(
        id: 'e3',
        title: 'Volleyball night',
        category: EventCategory.sports,
        dateTime: at(3, 20),
        location: 'Sports Center Volleyball Court',
        maxParticipants: 12,
        description: 'Mixed teams, we rotate every set.',
        organizerId: 'u3',
        attendeeIds: ['u3', 'u1', 'u4'],
      ),
      Event(
        id: 'e4',
        title: 'Board games at UC',
        category: EventCategory.social,
        dateTime: at(5, 19),
        location: 'University Center',
        maxParticipants: 8,
        description: 'Bring your favourite game. Catan and Codenames provided.',
        organizerId: 'u1',
        attendeeIds: ['u1', 'u5'],
      ),
      Event(
        id: 'e5',
        title: 'MATH201 problem solving',
        category: EventCategory.study,
        dateTime: at(9, 16),
        location: 'FENS',
        maxParticipants: 10,
        description: 'Working through last year\'s midterm together.',
        organizerId: 'u4',
        attendeeIds: ['u4'],
      ),
    ];
  }
}
