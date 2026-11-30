import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class BusinessPdfDocuments {
  const BusinessPdfDocuments._();

  static Future<Uint8List> invoice(Map<String, dynamic> invoice) async {
    final document = pw.Document();
    final businessName = _value(invoice['business_name']);
    final address = [
      invoice['business_address'],
      invoice['business_city'],
      invoice['business_state'],
      invoice['business_postal_code'],
      invoice['business_country'],
    ].map(_value).where((value) => value.isNotEmpty).join(', ');
    final contact = [
      invoice['business_phone'],
      invoice['business_email'],
      invoice['business_tax_id'],
    ].map(_value).where((value) => value.isNotEmpty).join('  |  ');
    final rawItems = invoice['items'];
    final items = rawItems is List ? rawItems : const <dynamic>[];
    final itemRows = <List<dynamic>>[
      for (final rawItem in items)
        if (rawItem is Map)
          [
            [
              rawItem['item_name'],
              rawItem['sku'],
            ].map(_value).where((value) => value.isNotEmpty).join('\n'),
            '${_value(rawItem['quantity'], fallback: '0')} ${_value(rawItem['unit'])}'
                .trim(),
            _value(rawItem['gross_weight_g'], fallback: '-'),
            _value(rawItem['net_weight_g'], fallback: '-'),
            _value(rawItem['unit_rate'], fallback: '0.00'),
            _value(rawItem['making_charge'], fallback: '0.00'),
            _value(rawItem['line_total'], fallback: '0.00'),
          ],
    ];

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: await _theme,
        margin: const pw.EdgeInsets.fromLTRB(34, 34, 34, 38),
        maxPages: 1000,
        header: (_) => _pageHeader(businessName),
        footer: _footer,
        build: (_) => [
          pw.Text('SALES INVOICE', style: _title),
          if (invoice['legal_name'] != null &&
              _value(invoice['legal_name']).isNotEmpty)
            pw.Text(_value(invoice['legal_name']), style: _muted),
          if (address.isNotEmpty) pw.Text(address, style: _muted),
          if (contact.isNotEmpty) pw.Text(contact, style: _muted),
          pw.SizedBox(height: 12),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _detail('Invoice number', invoice['bill_number']),
              ),
              pw.Expanded(child: _detail('Invoice date', invoice['billed_at'])),
              pw.Expanded(child: _detail('Due date', invoice['due_date'])),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(9),
            decoration: pw.BoxDecoration(
              color: _pale,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: _detail('Bill to', invoice['customer_name']),
          ),
          pw.SizedBox(height: 14),
          pw.Text('Items', style: _section),
          pw.SizedBox(height: 6),
          _table(
            headers: const [
              'Item / SKU',
              'Qty / Unit',
              'Gross g',
              'Net g',
              'Rate ₹/g',
              'Making ₹',
              'Amount ₹',
            ],
            rows: itemRows,
            columnWidths: const {
              0: pw.FlexColumnWidth(3.1),
              1: pw.FlexColumnWidth(1.15),
              2: pw.FlexColumnWidth(1.1),
              3: pw.FlexColumnWidth(1.0),
              4: pw.FlexColumnWidth(1.1),
              5: pw.FlexColumnWidth(1.1),
              6: pw.FlexColumnWidth(1.25),
            },
            fontSize: 7.1,
          ),
          if (itemRows.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 10),
              child: pw.Text('No line items were recorded.', style: _muted),
            ),
          pw.SizedBox(height: 14),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.SizedBox(
              width: 255,
              child: _totals([
                (
                  label: 'Subtotal',
                  value: invoice['subtotal'],
                  emphasize: false,
                ),
                (
                  label: 'Discount',
                  value: invoice['discount_amount'],
                  emphasize: false,
                ),
                (
                  label:
                      'Tax (${_value(invoice['tax_percent'], fallback: '0')}%)',
                  value: invoice['tax_amount'],
                  emphasize: false,
                ),
                (
                  label: 'Total',
                  value: invoice['total_amount'],
                  emphasize: true,
                ),
                (
                  label: 'Paid',
                  value: invoice['paid_amount'],
                  emphasize: false,
                ),
                (
                  label: 'Balance due',
                  value: invoice['balance_due'],
                  emphasize: true,
                ),
              ]),
            ),
          ),
          if (_value(invoice['notes']).isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text('Notes', style: _section),
            pw.SizedBox(height: 4),
            pw.Text(_value(invoice['notes'])),
          ],
          pw.SizedBox(height: 18),
          pw.Text('Thank you for your business.', style: _muted),
        ],
      ),
    );
    return document.save();
  }

  static Future<Uint8List> report(Map<String, dynamic> report) async {
    final document = pw.Document();
    final title = _value(report['report_title'], fallback: 'Business Report');
    final summary = report['summary'];
    final metrics = summary is Map ? _flattenSummary(summary) : const [];
    final rawRows = report['rows'];
    final rows = rawRows is List ? rawRows : const <dynamic>[];

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: await _theme,
        margin: const pw.EdgeInsets.fromLTRB(34, 34, 34, 38),
        maxPages: 1000,
        header: (_) => _pageHeader('Raj Silver Industries'),
        footer: _footer,
        build: (_) => [
          pw.Text(title, style: _title),
          pw.Text(
            'Period: ${_value(report['from'])} to ${_value(report['to'])}',
            style: _muted,
          ),
          if (metrics.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text('Period summary', style: _section),
            pw.SizedBox(height: 6),
            _table(
              headers: const ['Metric', 'Value'],
              rows: [
                for (final metric in metrics) [metric.key, metric.value],
              ],
              columnWidths: const {
                0: pw.FlexColumnWidth(1.0),
                1: pw.FlexColumnWidth(1.8),
              },
            ),
          ],
          pw.SizedBox(height: 16),
          pw.Text(
            'Records (${_value(report['total_rows'], fallback: '${rows.length}')})',
            style: _section,
          ),
          if (rows.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 10),
              child: pw.Text(
                'No records match this date range.',
                style: _muted,
              ),
            ),
          for (var index = 0; index < rows.length; index++)
            if (rows[index] is Map) ...[
              pw.SizedBox(height: 9),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration: pw.BoxDecoration(
                  color: _pale,
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(3),
                  ),
                ),
                child: pw.Text('Record ${index + 1}', style: _section),
              ),
              for (final entry in (rows[index] as Map).entries)
                pw.Padding(
                  padding: const pw.EdgeInsets.fromLTRB(8, 4, 8, 2),
                  child: pw.RichText(
                    text: pw.TextSpan(
                      children: [
                        pw.TextSpan(
                          text: '${_label(entry.key.toString())}: ',
                          style: _bold,
                        ),
                        pw.TextSpan(
                          text: _reportValue(entry.key.toString(), entry.value),
                        ),
                      ],
                    ),
                  ),
                ),
              pw.Divider(color: _line),
            ],
        ],
      ),
    );
    return document.save();
  }

  static pw.Widget _pageHeader(String title) => pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 12),
    padding: const pw.EdgeInsets.only(bottom: 7),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.8)),
    ),
    child: pw.Text(title, style: _brand),
  );

  static pw.Widget _footer(pw.Context context) => pw.Container(
    alignment: pw.Alignment.centerRight,
    margin: const pw.EdgeInsets.only(top: 10),
    padding: const pw.EdgeInsets.only(top: 6),
    decoration: const pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: _line, width: 0.6)),
    ),
    child: pw.Text(
      'Raj Silver Industries  |  Page ${context.pageNumber} of ${context.pagesCount}',
      style: _muted,
    ),
  );

  static pw.Widget _detail(String label, Object? value) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(label, style: _muted),
      pw.SizedBox(height: 3),
      pw.Text(_value(value, fallback: '-'), style: _bold),
    ],
  );

  static pw.Widget _table({
    required List<String> headers,
    required List<List<dynamic>> rows,
    required Map<int, pw.TableColumnWidth> columnWidths,
    double fontSize = 8,
  }) => pw.TableHelper.fromTextArray(
    headers: headers,
    data: rows,
    columnWidths: columnWidths,
    cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
    headerPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
    headerDecoration: const pw.BoxDecoration(color: _ink),
    headerStyle: pw.TextStyle(
      color: PdfColors.white,
      fontSize: fontSize,
      fontWeight: pw.FontWeight.bold,
    ),
    cellStyle: pw.TextStyle(fontSize: fontSize),
    cellAlignment: pw.Alignment.centerLeft,
    headerAlignment: pw.Alignment.centerLeft,
    border: const pw.TableBorder(
      horizontalInside: pw.BorderSide(color: _line, width: 0.5),
      bottom: pw.BorderSide(color: _line, width: 0.5),
    ),
  );

  static pw.Widget _totals(
    List<({String label, Object? value, bool emphasize})> lines,
  ) => pw.Table(
    columnWidths: const {0: pw.FlexColumnWidth(1.25), 1: pw.FlexColumnWidth(1)},
    children: [
      for (final line in lines)
        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 4),
              child: pw.Text(line.label, style: line.emphasize ? _bold : null),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 4),
              child: pw.Text(
                '₹ ${_value(line.value, fallback: '0.00')}',
                textAlign: pw.TextAlign.right,
                style: line.emphasize ? _bold : null,
              ),
            ),
          ],
        ),
    ],
  );

  static List<MapEntry<String, String>> _flattenSummary(Map summary) {
    final metrics = <MapEntry<String, String>>[];
    void visit(String prefix, Object? value) {
      if (value is Map && value.isNotEmpty) {
        for (final entry in value.entries) {
          final key = [
            prefix,
            entry.key.toString(),
          ].where((part) => part.isNotEmpty).join(' ');
          visit(key, entry.value);
        }
      } else {
        metrics.add(MapEntry(_label(prefix), _reportValue(prefix, value)));
      }
    }

    for (final entry in summary.entries) {
      visit(entry.key.toString(), entry.value);
    }
    return metrics;
  }

  static String _label(String value) => value
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');

  static String _reportValue(String key, Object? value) {
    final normalized = key.toLowerCase();
    final isMoney = RegExp(
      r'(^|_)(amount|rate|charge|payments?|paid|balance|discount|income|expenses?|revenue|receivables?|payables?|settled|price|cost)(_|$)',
    ).hasMatch(normalized);
    final text = _value(value);
    return isMoney && text.isNotEmpty && text != '-' ? '₹ $text' : text;
  }

  static String _value(Object? value, {String fallback = '-'}) {
    if (value == null) return fallback;
    if (value is Map) {
      return value.entries
          .map(
            (entry) =>
                '${_label(entry.key.toString())}: ${_value(entry.value)}',
          )
          .join(', ');
    }
    if (value is Iterable) return value.map(_value).join(', ');
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  static final Future<pw.ThemeData> _theme = _loadTheme();

  static Future<pw.ThemeData> _loadTheme() async {
    final regularFontData = await rootBundle.load(
      'assets/fonts/Roboto-Regular.ttf',
    );
    final boldFontData = await rootBundle.load('assets/fonts/Roboto-Bold.ttf');
    final fontData = await rootBundle.load(
      'assets/fonts/NotoSansDevanagari.ttf',
    );
    return pw.ThemeData.withFont(
      base: pw.Font.ttf(regularFontData),
      bold: pw.Font.ttf(boldFontData),
      fontFallback: [pw.Font.ttf(fontData)],
    );
  }

  static final _brand = pw.TextStyle(
    fontSize: 16,
    fontWeight: pw.FontWeight.bold,
    color: _ink,
  );
  static const _title = pw.TextStyle(
    fontSize: 18,
    fontWeight: pw.FontWeight.bold,
    color: _ink,
  );
  static const _section = pw.TextStyle(
    fontSize: 10,
    fontWeight: pw.FontWeight.bold,
    color: _ink,
  );
  static const _bold = pw.TextStyle(fontWeight: pw.FontWeight.bold);
  static const _muted = pw.TextStyle(fontSize: 8, color: _mutedColor);
  static const _ink = PdfColor(0.12, 0.13, 0.15);
  static const _mutedColor = PdfColor(0.39, 0.42, 0.47);
  static const _pale = PdfColor(0.93, 0.95, 0.98);
  static const _line = PdfColor(0.82, 0.84, 0.87);
}
