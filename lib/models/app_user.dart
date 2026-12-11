/// A registered SuMeet user (Sabancı University student or staff member).
///
/// Stored in Firestore at `users/{id}`, where [id] is the Firebase Auth uid.
/// Events keep user ids (organizerId, attendeeIds), so these must be uids.
class AppUser {
  final String id;
  final String fullName;
  final String email;
  final String department;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.department,
  });

  /// Reads a `users/{id}` document. Missing fields become empty strings so a
  /// half-written profile never crashes a screen.
  factory AppUser.fromMap(String id, Map<String, dynamic>? data) {
    final d = data ?? const {};
    return AppUser(
      id: id,
      fullName: (d['fullName'] as String?) ?? '',
      email: (d['email'] as String?) ?? '',
      department: (d['department'] as String?) ?? '',
    );
  }

  /// The fields saved in `users/{id}` (the id is the document id).
  Map<String, dynamic> toMap() => {
    'fullName': fullName,
    'email': email,
    'department': department,
  };

  /// "Ayşe Yılmaz" -> "Ayşe Y." (used in attendee lists).
  String get shortName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length < 2) return fullName;
    return '${parts.first} ${parts.last[0]}.';
  }

  /// First letter for the avatar circle.
  String get initial => fullName.isEmpty ? '?' : fullName[0].toUpperCase();

  AppUser copyWith({String? fullName, String? department}) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      department: department ?? this.department,
    );
  }

  @override
  bool operator ==(Object other) => other is AppUser && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
