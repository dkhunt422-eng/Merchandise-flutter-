class BusinessReport {
  const BusinessReport({
    required this.type,
    required this.from,
    required this.to,
    required this.summary,
    required this.rows,
    required this.currentPage,
    required this.lastPage,
    required this.totalRows,
  });

  final String type;
  final String from;
  final String to;
  final Map<String, dynamic> summary;
  final List<Map<String, dynamic>> rows;
  final int currentPage;
  final int lastPage;
  final int totalRows;

  factory BusinessReport.fromJson(Map<String, dynamic> json) {
    final pagination = json['pagination'] as Map<String, dynamic>? ?? const {};
    final rows = json['rows'] as List<dynamic>? ?? const [];
    return BusinessReport(
      type: json['report'] as String? ?? '',
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      summary: json['summary'] as Map<String, dynamic>? ?? const {},
      rows: rows.whereType<Map<String, dynamic>>().toList(growable: false),
      currentPage: pagination['current_page'] as int? ?? 1,
      lastPage: pagination['last_page'] as int? ?? 1,
      totalRows: pagination['total'] as int? ?? rows.length,
    );
  }
}
