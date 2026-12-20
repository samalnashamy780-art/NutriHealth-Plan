class AuditEvent {
  const AuditEvent({
    required this.auditEventId,
    required this.eventType,
    required this.dataReleaseId,
    required this.actorUserId,
    required this.actorName,
    required this.actorEmail,
    required this.entityType,
    required this.entityId,
    required this.actionName,
    required this.reviewDecision,
    required this.comments,
    required this.oldData,
    required this.newData,
    required this.eventAt,
  });

  final int auditEventId;
  final String eventType;
  final int? dataReleaseId;
  final int actorUserId;
  final String? actorName;
  final String? actorEmail;
  final String? entityType;
  final int? entityId;
  final String? actionName;
  final String? reviewDecision;
  final String? comments;
  final Map<String, dynamic>? oldData;
  final Map<String, dynamic>? newData;
  final String eventAt;

  static AuditEvent fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? map(dynamic value) =>
        value is Map ? Map<String, dynamic>.from(value) : null;

    return AuditEvent(
      auditEventId: json['audit_event_id'] as int,
      eventType: json['event_type'] as String,
      dataReleaseId: json['data_release_id'] as int?,
      actorUserId: json['actor_user_id'] as int,
      actorName: json['actor_name'] as String?,
      actorEmail: json['actor_email'] as String?,
      entityType: json['entity_type'] as String?,
      entityId: json['entity_id'] as int?,
      actionName: json['action_name'] as String?,
      reviewDecision: json['review_decision'] as String?,
      comments: json['comments'] as String?,
      oldData: map(json['old_data']),
      newData: map(json['new_data']),
      eventAt: json['event_at'] as String,
    );
  }
}

class AuditEventPage {
  const AuditEventPage({
    required this.events,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<AuditEvent> events;
  final int currentPage;
  final int lastPage;
  final int total;
}
