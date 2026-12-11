import 'package:cloud_firestore/cloud_firestore.dart';

/// Event categories, matching the filter chips on Home.
enum EventCategory {
  sports('Sports'),
  study('Study'),
  social('Social'),
  other('Other');

  final String label;
  const EventCategory(this.label);

  /// Stored as the enum name ("sports"). Unknown or missing values become
  /// [EventCategory.other] instead of crashing.
  static EventCategory fromName(Object? name) => EventCategory.values
      .firstWhere((c) => c.name == name, orElse: () => EventCategory.other);
}

/// A campus event. Immutable: changes go through [EventService], which
/// replaces the stored instance with a [copyWith] result.
class Event {
  final String id;
  final String title;
  final EventCategory category;
  final DateTime dateTime;
  final String location;
  final int maxParticipants;
  final String description;
  final String organizerId;

  /// Everyone attending, organizer included (the organizer is added on create).
  final List<String> attendeeIds;

  /// Optional cover image (asset path or URL). Null shows a placeholder.
  final String? imageUrl;

  const Event({
    required this.id,
    required this.title,
    required this.category,
    required this.dateTime,
    required this.location,
    required this.maxParticipants,
    required this.description,
    required this.organizerId,
    required this.attendeeIds,
    this.imageUrl,
  });

  /// Builds an Event from a Firestore document (or any map with the same
  /// keys). Every field has a safe fallback, so a missing or malformed field
  /// never crashes the app.
  factory Event.fromMap(String id, Map<String, dynamic>? map) {
    final m = map ?? const <String, dynamic>{};
    final image = m['imageUrl'];
    return Event(
      id: id,
      title: _asString(m['title']),
      category: EventCategory.fromName(m['category']),
      dateTime: _asDateTime(m['dateTime']),
      location: _asString(m['location']),
      maxParticipants: _asInt(m['maxParticipants']),
      description: _asString(m['description']),
      organizerId: _asString(m['organizerId']),
      attendeeIds: m['attendeeIds'] is List
          ? (m['attendeeIds'] as List).whereType<String>().toList()
          : <String>[],
      imageUrl: image is String && image.isNotEmpty ? image : null,
    );
  }

  /// Map stored in Firestore. The id is the document id, so it is not stored.
  Map<String, dynamic> toMap() => {
    'title': title,
    'category': category.name,
    'dateTime': Timestamp.fromDate(dateTime),
    'location': location,
    'maxParticipants': maxParticipants,
    'description': description,
    'organizerId': organizerId,
    'attendeeIds': attendeeIds,
    'imageUrl': imageUrl,
  };

  static String _asString(Object? v) => v is String ? v : '';

  static int _asInt(Object? v) {
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  /// Accepts a Firestore Timestamp, DateTime, epoch milliseconds or ISO text.
  /// Missing dates become 1970, so the event counts as past and is hidden.
  static DateTime _asDateTime(Object? v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String) {
      final parsed = DateTime.tryParse(v);
      if (parsed != null) return parsed;
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  int get attendeeCount => attendeeIds.length;
  int get spotsLeft => maxParticipants - attendeeCount;
  bool get isFull => attendeeCount >= maxParticipants;
  bool get isPast => dateTime.isBefore(DateTime.now());

  /// "3 / 6 joined"
  String get capacityLabel => '$attendeeCount / $maxParticipants joined';

  bool isOrganizer(String userId) => organizerId == userId;
  bool isAttending(String userId) => attendeeIds.contains(userId);

  Event copyWith({
    String? title,
    EventCategory? category,
    DateTime? dateTime,
    String? location,
    int? maxParticipants,
    String? description,
    List<String>? attendeeIds,
    String? imageUrl,
  }) {
    return Event(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      dateTime: dateTime ?? this.dateTime,
      location: location ?? this.location,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      description: description ?? this.description,
      organizerId: organizerId,
      attendeeIds: attendeeIds ?? this.attendeeIds,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  @override
  bool operator ==(Object other) => other is Event && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
