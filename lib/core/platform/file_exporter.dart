import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'business_pdf_documents.dart';

class FileExporter {
  const FileExporter();

  static const MethodChannel _channel = MethodChannel('raj_silver/file_export');

  static bool get supportsMobileExports =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<String> saveCsv({
    required String fileName,
    required String contents,
  }) async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _share(
        fileName: fileName,
        mimeType: 'text/csv',
        bytes: Uint8List.fromList(utf8.encode(contents)),
      );
      return 'Share sheet opened';
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw _unsupported();
    }

    final uri = await _channel.invokeMethod<String>('saveCsv', {
      'file_name': fileName,
      'contents': contents,
    });
    if (uri == null || uri.isEmpty) {
      throw PlatformException(
        code: 'empty_result',
        message: 'The file was not saved.',
      );
    }
    return uri;
  }

  Future<String> saveInvoicePdf(Map<String, dynamic> invoice) async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final billNumber = _safeFilePart(invoice['bill_number'], 'invoice');
      final fileName = 'Raj-Silver-$billNumber.pdf';
      await Printing.sharePdf(
        bytes: await BusinessPdfDocuments.invoice(invoice),
        filename: fileName,
      );
      return 'Share sheet opened';
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw _unsupported();
    }

    final uri = await _channel.invokeMethod<String>('saveInvoicePdf', invoice);
    if (uri == null || uri.isEmpty) {
      throw PlatformException(
        code: 'empty_result',
        message: 'The PDF was not saved.',
      );
    }
    return uri;
  }

  Future<String> saveReportPdf(Map<String, dynamic> report) async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final reportName = _safeFilePart(report['report_type'], 'report');
      final from = _safeFilePart(report['from'], '');
      final to = _safeFilePart(report['to'], '');
      final fileName = 'Raj-Silver-$reportName-$from-$to.pdf';
      await Printing.sharePdf(
        bytes: await BusinessPdfDocuments.report(report),
        filename: fileName,
      );
      return 'Share sheet opened';
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw _unsupported();
    }

    final uri = await _channel.invokeMethod<String>('saveReportPdf', report);
    if (uri == null || uri.isEmpty) {
      throw PlatformException(
        code: 'empty_result',
        message: 'The report PDF was not saved.',
      );
    }
    return uri;
  }

  Future<void> _share({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        title: fileName,
        subject: fileName,
        files: [XFile.fromData(bytes, name: fileName, mimeType: mimeType)],
      ),
    );
    if (result.status == ShareResultStatus.unavailable) {
      throw PlatformException(
        code: 'share_unavailable',
        message: 'No app is available to share this file.',
      );
    }
  }

  String _safeFilePart(Object? value, String fallback) {
    final sanitized = (value?.toString() ?? fallback)
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '-')
        .replaceAll(RegExp(r'^[-._]+|[-._]+$'), '');
    return sanitized.isEmpty ? fallback : sanitized;
  }

  PlatformException _unsupported() => PlatformException(
    code: 'unsupported_platform',
    message: 'File exports are available in the Android and iOS apps.',
  );
}
