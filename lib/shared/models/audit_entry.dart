import 'package:cloud_firestore/cloud_firestore.dart';

/// One timestamped line of the activity log (US-39).
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.action,
    required this.actorId,
    required this.actorName,
    required this.actorRole,
    required this.applicationId,
    required this.details,
    this.createdAt,
  });

  final String id;
  final String action;
  final String actorId;
  final String actorName;
  final String actorRole;
  final String applicationId;
  final String details;
  final DateTime? createdAt;

  static AuditEntry fromMap(String id, Map<String, dynamic> m) {
    final created = m['createdAt'];
    return AuditEntry(
      id: id,
      action: m['action'] as String? ?? '',
      actorId: m['actorId'] as String? ?? '',
      actorName: m['actorName'] as String? ?? '',
      actorRole: m['actorRole'] as String? ?? '',
      applicationId: m['applicationId'] as String? ?? '',
      details: m['details'] as String? ?? '',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
