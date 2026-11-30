import '../../core/platform/file_exporter.dart';

class ReportPdfExporter {
  ReportPdfExporter([FileExporter exporter = const FileExporter()])
    : _exporter = exporter;

  final FileExporter _exporter;

  Future<String> export({
    required String reportType,
    required String reportTitle,
    required String from,
    required String to,
    required Map<String, dynamic> summary,
    required List<Map<String, dynamic>> rows,
  }) => _exporter.saveReportPdf({
    'report_type': reportType,
    'report_title': reportTitle,
    'from': from,
    'to': to,
    'summary': summary,
    'rows': rows,
  });
}
