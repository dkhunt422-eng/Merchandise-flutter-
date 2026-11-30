import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/auth/auth_user.dart';
import '../../core/network/api_exception.dart';
import '../../core/platform/file_exporter.dart';
import 'report_models.dart';
import 'report_pdf_exporter.dart';
import 'reports_repository.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late DateTime _from;
  late DateTime _to;
  String? _type;
  BusinessReport? _report;
  String? _error;
  bool _loading = true;
  String? _exporting;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = DateTime(now.year, now.month, 1);
    _to = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reports = _availableReports(context.read<AuthController>().user!);
      if (reports.isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      _type = reports.first.$1;
      if (mounted) _load();
    });
  }

  Future<void> _load({int page = 1}) async {
    final type = _type;
    if (type == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await context.read<ReportsRepository>().getReport(
        type: type,
        from: _date(_from),
        to: _date(_to),
        page: page,
      );
      if (mounted) {
        setState(() {
          _report = report;
          _loading = false;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _chooseDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (range == null || !mounted) return;
    setState(() {
      _from = range.start;
      _to = range.end;
      _report = null;
    });
    _load();
  }

  Future<void> _exportCsv() async {
    final type = _type;
    if (type == null || _exporting != null) return;
    final from = _date(_from);
    final to = _date(_to);
    setState(() => _exporting = 'csv');
    try {
      final rows = await context.read<ReportsRepository>().getAllRows(
        type: type,
        from: from,
        to: to,
      );
      final keys = rows.isEmpty ? const <String>[] : rows.first.keys.toList();
      final headers = ['report_type', 'from', 'to', ...keys];
      final lines = <String>[
        headers.map(_csvCell).join(','),
        for (final row in rows)
          [
            type,
            from,
            to,
            for (final key in keys) row[key],
          ].map(_csvCell).join(','),
      ];
      if (rows.isEmpty) {
        lines.add([type, from, to].map(_csvCell).join(','));
      }
      final fileName = 'rsi_${type}_${from}_$to.csv';
      final location = await const FileExporter().saveCsv(
        fileName: fileName,
        contents: '\uFEFF${lines.join('\r\n')}\r\n',
      );
      if (mounted) {
        final message = defaultTargetPlatform == TargetPlatform.iOS
            ? 'CSV export opened in the share sheet.'
            : 'CSV saved: $location';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not save the CSV file.');
      }
    } finally {
      if (mounted) setState(() => _exporting = null);
    }
  }

  Future<void> _exportPdf() async {
    final type = _type;
    final report = _report;
    if (type == null || report == null || _exporting != null) return;
    final from = _date(_from);
    final to = _date(_to);
    final user = context.read<AuthController>().user!;
    final title = _availableReports(
      user,
    ).firstWhere((option) => option.$1 == type).$2;
    setState(() => _exporting = 'pdf');
    try {
      final rows = await context.read<ReportsRepository>().getAllRows(
        type: type,
        from: from,
        to: to,
      );
      final location = await ReportPdfExporter().export(
        reportType: type,
        reportTitle: title,
        from: from,
        to: to,
        summary: report.summary,
        rows: rows,
      );
      if (mounted) {
        final message = defaultTargetPlatform == TargetPlatform.iOS
            ? 'PDF export opened in the share sheet.'
            : 'PDF saved: $location';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not save the PDF file.');
      }
    } finally {
      if (mounted) setState(() => _exporting = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    final reports = _availableReports(user);
    if (!user.can('reports.view') || reports.isEmpty) {
      return const Scaffold(
        body: Center(
          child: Text('You do not have permission to view reports.'),
        ),
      );
    }
    final report = _report;
    return Scaffold(
      appBar: AppBar(title: const Text('Reports & Analytics')),
      body: RefreshIndicator(
        onRefresh: () => _load(page: report?.currentPage ?? 1),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _type ?? reports.first.$1,
              decoration: const InputDecoration(
                labelText: 'Report',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final option in reports)
                  DropdownMenuItem(value: option.$1, child: Text(option.$2)),
              ],
              onChanged: (value) {
                if (value == null || _exporting != null) return;
                setState(() {
                  _type = value;
                  _report = null;
                });
                _load();
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _exporting == null ? _chooseDates : null,
              icon: Icon(Icons.date_range_outlined),
              label: Text('${_date(_from)}  –  ${_date(_to)}'),
            ),
            const SizedBox(height: 18),
            if (report != null && FileExporter.supportsMobileExports)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _exporting != null || _loading
                          ? null
                          : _exportCsv,
                      icon: _exporting == 'csv'
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(Icons.table_view_outlined),
                      label: Text(
                        _exporting == 'csv' ? 'Preparing...' : 'Export CSV',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _exporting != null || _loading
                          ? null
                          : _exportPdf,
                      icon: _exporting == 'pdf'
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(Icons.picture_as_pdf_outlined),
                      label: Text(
                        _exporting == 'pdf' ? 'Preparing...' : 'Export PDF',
                      ),
                    ),
                  ),
                ],
              ),
            if (report != null && !FileExporter.supportsMobileExports)
              Text(
                'CSV and PDF export are available in the Android and iOS apps.',
                style: TextStyle(color: appMuted),
              ),
            const SizedBox(height: 14),
            if (_loading && report == null)
              const Padding(
                padding: EdgeInsets.all(42),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && report == null)
              _messageCard(_error!, _load)
            else if (report == null)
              _messageCard('No report data is available.', _load)
            else ...[
              _summaryCard(report),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Records (${report.totalRows})',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (_loading)
                    const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (report.rows.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(22),
                    child: Text(
                      'No records match this date range.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                for (final row in report.rows) _rowCard(row),
              if (_error != null) _messageCard(_error!, _load),
              if (report.lastPage > 1) _pagination(report),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(BusinessReport report) {
    final entries = <(String, String)>[];
    for (final entry in report.summary.entries) {
      final value = entry.value;
      if (value is Map) {
        for (final nested in value.entries) {
          if (nested.value is Map) {
            for (final metric in (nested.value as Map).entries) {
              entries.add((
                '${_label(nested.key.toString())} ${_label(metric.key.toString())}',
                _formatValue(metric.value, metric.key.toString()),
              ));
            }
          } else {
            entries.add((
              '${_label(entry.key)} ${_label(nested.key.toString())}',
              _formatValue(nested.value, nested.key.toString()),
            ));
          }
        }
      } else {
        entries.add((_label(entry.key), _formatValue(value, entry.key)));
      }
    }
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Period summary',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              '${_date(_from)} to ${_date(_to)}',
              style: TextStyle(color: appMuted),
            ),
            Divider(height: 24),
            if (entries.isEmpty)
              const Text('No summary totals for this report.')
            else
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) Divider(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entries[i].$1,
                        style: TextStyle(color: appMuted),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      entries[i].$2,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
          ],
        ),
      ),
    );
  }

  Widget _rowCard(Map<String, dynamic> row) {
    final titleKey =
        const [
          'job_number',
          'bill_number',
          'purchase_number',
          'customer',
          'supplier',
          'employee',
          'item_name',
          'category',
        ].firstWhere(
          row.containsKey,
          orElse: () => row.isEmpty ? '' : row.keys.first,
        );
    final title = titleKey.isEmpty
        ? 'Record'
        : row[titleKey]?.toString() ?? 'Record';
    final details = row.entries
        .where((entry) => entry.key != titleKey)
        .toList();
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.w700)),
            if (details.isNotEmpty) ...[
              const SizedBox(height: 6),
              for (final entry in details)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    '${_label(entry.key)}: ${_formatValue(entry.value, entry.key)}',
                    style: TextStyle(color: appMuted),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _messageCard(String message, VoidCallback retry) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: retry,
            icon: Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );

  Widget _pagination(BusinessReport report) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        onPressed: report.currentPage <= 1
            ? null
            : () => _load(page: report.currentPage - 1),
        icon: Icon(Icons.chevron_left),
      ),
      Text('${report.currentPage} / ${report.lastPage}'),
      IconButton(
        onPressed: report.currentPage >= report.lastPage
            ? null
            : () => _load(page: report.currentPage + 1),
        icon: Icon(Icons.chevron_right),
      ),
    ],
  );

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  List<(String, String)> _availableReports(AuthUser user) => [
    if (user.can('inventory.view')) ('inventory', 'Inventory'),
    if (user.can('production.view')) ('production', 'Production'),
    if (user.can('bills.view')) ('sales', 'Sales'),
    if (user.can('purchases.view')) ('purchases', 'Purchases'),
    if (user.can('customers.view') && user.can('bills.view'))
      ('customers', 'Customers'),
    if (user.can('suppliers.view') && user.can('purchases.view'))
      ('suppliers', 'Suppliers'),
    if (user.can('employees.view')) ('employees', 'Employees and attendance'),
    if (user.can('finance.view')) ('financial', 'Financial'),
  ];
}

String _label(String key) => key
    .replaceAll('_', ' ')
    .split(' ')
    .map(
      (part) =>
          part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}',
    )
    .join(' ');

String _formatValue(dynamic value, String key) {
  if (value == null) return '—';
  final text = value.toString();
  if (key.contains('amount') ||
      key.contains('paid') ||
      key.contains('balance') ||
      key.contains('expenses') ||
      key.contains('sales') ||
      key.contains('purchase')) {
    return '₹$text';
  }
  if (key.contains('weight')) return '$text g';
  return text.replaceAll('_', ' ');
}

String _date(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _csvCell(dynamic value) {
  var text = value?.toString() ?? '';
  final numeric = RegExp(r'^-?\d+(\.\d+)?$').hasMatch(text);
  if (!numeric && RegExp(r'^[=+\-@]').hasMatch(text)) text = "'$text";
  if (text.contains(',') || text.contains('"') || text.contains('\n')) {
    text = '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
