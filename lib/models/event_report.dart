import 'package:cloud_firestore/cloud_firestore.dart';

/// Reasons offered in the "Report event" bottom sheet.
enum ReportReason {
  spam('Spam'),
  inappropriate('Inappropriate content'),
  fake('Fake event'),
  other('Other');

  final String label;
  const ReportReason(this.label);

  static ReportReason fromName(Object? name) => ReportReason.values.firstWhere(
    (r) => r.name == name,
    orElse: () => ReportReason.other,
  );
}

class EventReport {
  final String eventId;
  final String reporterId;
  final ReportReason reason;
  final DateTime createdAt;

  const EventReport({
    required this.eventId,
    required this.reporterId,
    required this.reason,
    required this.createdAt,
  });

  /// One report per user per event: the document id is "eventId_reporterId".
  String get docId => '${eventId}_$reporterId';

  factory EventReport.fromMap(Map<String, dynamic>? map) {
    final m = map ?? const <String, dynamic>{};
    final created = m['createdAt'];
    return EventReport(
      eventId: m['eventId'] is String ? m['eventId'] as String : '',
      reporterId: m['reporterId'] is String ? m['reporterId'] as String : '',
      reason: ReportReason.fromName(m['reason']),
      createdAt: created is Timestamp
          ? created.toDate()
          : DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toMap() => {
    'eventId': eventId,
    'reporterId': reporterId,
    'reason': reason.name,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
