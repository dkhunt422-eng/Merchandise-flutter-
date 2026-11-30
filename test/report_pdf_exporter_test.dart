import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchandise/features/reports/report_pdf_exporter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('raj_silver/file_export');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'report PDF export sends the complete report to the platform writer',
    () async {
      MethodCall? received;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            received = call;
            return 'content://downloads/report.pdf';
          });

      final location = await ReportPdfExporter().export(
        reportType: 'sales',
        reportTitle: 'Sales',
        from: '2026-11-01',
        to: '2026-11-27',
        summary: const {'total_amount': '125.00'},
        rows: const [
          {'bill_number': 'INV-1', 'total_amount': '125.00'},
        ],
      );

      expect(location, 'content://downloads/report.pdf');
      expect(received?.method, 'saveReportPdf');
      expect(received?.arguments, {
        'report_type': 'sales',
        'report_title': 'Sales',
        'from': '2026-11-01',
        'to': '2026-11-27',
        'summary': {'total_amount': '125.00'},
        'rows': [
          {'bill_number': 'INV-1', 'total_amount': '125.00'},
        ],
      });
    },
  );
}
