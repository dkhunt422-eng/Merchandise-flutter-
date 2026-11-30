class AuditLogRecord {
  const AuditLogRecord({
    required this.id,
    required this.event,
    required this.method,
    required this.status,
    required this.createdAt,
    this.actor,
    this.route,
    this.subjectType,
    this.subjectId,
    this.ipAddress,
    this.userAgent,
    this.payload = const {},
  });

  final int id;
  final String event;
  final String method;
  final int status;
  final DateTime? createdAt;
  final Map<String, dynamic>? actor;
  final String? route;
  final String? subjectType;
  final String? subjectId;
  final String? ipAddress;
  final String? userAgent;
  final Map<String, dynamic> payload;

  factory AuditLogRecord.fromJson(Map<String, dynamic> json) => AuditLogRecord(
    id: json['id'] as int,
    event: json['event'] as String? ?? '',
    method: json['http_method'] as String? ?? '',
    status: json['response_status'] as int? ?? 0,
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    actor: _map(json['actor']),
    route: json['route'] as String?,
    subjectType: json['subject_type'] as String?,
    subjectId: json['subject_id']?.toString(),
    ipAddress: json['ip_address'] as String?,
    userAgent: json['user_agent'] as String?,
    payload: _map(json['payload']) ?? const {},
  );
}

class AuditLogPage {
  const AuditLogPage({
    required this.records,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<AuditLogRecord> records;
  final int currentPage;
  final int lastPage;
  final int total;

  factory AuditLogPage.fromJson(Map<String, dynamic> json) {
    final rows = json['data'] as List<dynamic>? ?? const [];
    final meta = _map(json['meta']) ?? const <String, dynamic>{};
    return AuditLogPage(
      records: rows
          .whereType<Map<String, dynamic>>()
          .map(AuditLogRecord.fromJson)
          .toList(growable: false),
      currentPage: meta['current_page'] as int? ?? 1,
      lastPage: meta['last_page'] as int? ?? 1,
      total: meta['total'] as int? ?? rows.length,
    );
  }
}

Map<String, dynamic>? _map(dynamic value) =>
    value is Map<String, dynamic> ? value : null;
