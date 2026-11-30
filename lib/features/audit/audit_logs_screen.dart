import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import 'audit_log_models.dart';
import 'audit_log_repository.dart';

class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  final _search = TextEditingController();
  Timer? _searchDelay;
  DateTimeRange? _range;
  AuditLogPage? _page;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchDelay?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await context.read<AuditLogRepository>().list(
        query: _search.text,
        from: _range == null ? null : _date(_range!.start),
        to: _range == null ? null : _date(_range!.end),
        page: page,
      );
      if (!mounted) return;
      setState(() {
        _page = result;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _chooseDates() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRange:
          _range ??
          DateTimeRange(start: DateTime(now.year, now.month, 1), end: now),
    );
    if (range == null || !mounted) return;
    setState(() => _range = range);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    if (!user.can('audit_logs.view')) {
      return const Scaffold(
        body: Center(
          child: Text('You do not have permission to view audit logs.'),
        ),
      );
    }
    final page = _page;
    return Scaffold(
      appBar: AppBar(title: const Text('Security audit log')),
      body: RefreshIndicator(
        onRefresh: () => _load(page: page?.currentPage ?? 1),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _search,
              onChanged: (_) {
                _searchDelay?.cancel();
                _searchDelay = Timer(
                  const Duration(milliseconds: 300),
                  () => _load(),
                );
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search actor, route, event, or record',
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _search.clear();
                          _load();
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _chooseDates,
                    icon: const Icon(Icons.date_range_outlined),
                    label: Text(
                      _range == null
                          ? 'Filter by date'
                          : '${_date(_range!.start)} to ${_date(_range!.end)}',
                    ),
                  ),
                ),
                if (_range != null)
                  IconButton(
                    tooltip: 'Clear date filter',
                    onPressed: () {
                      setState(() => _range = null);
                      _load();
                    },
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading && page == null)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && page == null)
              _message(_error!, _load)
            else if (page == null || page.records.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No audit records match these filters.'),
                ),
              )
            else ...[
              Text(
                'Events (${page.total})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final record in page.records) _recordCard(record),
              if (_error != null) _message(_error!, _load),
              if (_loading)
                const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              if (page.lastPage > 1) _pagination(page),
            ],
          ],
        ),
      ),
    );
  }

  Widget _recordCard(AuditLogRecord record) {
    final actor = record.actor;
    final target = record.subjectType == null
        ? null
        : '${record.subjectType!.split('\\').last}${record.subjectId == null ? '' : ' #${record.subjectId}'}';
    final time = record.createdAt?.toLocal().toString().split('.').first ?? '';
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        onTap: () => _showDetails(record),
        title: Text(
          record.event.split('\\').last,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            '${record.method} · ${record.status}',
            actor?['name']?.toString(),
            target,
            time,
          ].where((value) => value?.isNotEmpty == true).join(' · '),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  void _showDetails(AuditLogRecord record) {
    final details = <String, dynamic>{
      'actor': record.actor,
      'event': record.event,
      'route': record.route,
      'method': record.method,
      'status': record.status,
      'subject': record.subjectType,
      'subject_id': record.subjectId,
      'ip_address': record.ipAddress,
      'user_agent': record.userAgent,
      'payload': record.payload,
      'created_at': record.createdAt?.toIso8601String(),
    };
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Audit event'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 500),
          child: SingleChildScrollView(
            child: SelectableText(
              const JsonEncoder.withIndent('  ').convert(details),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _pagination(AuditLogPage page) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        onPressed: page.currentPage <= 1 || _loading
            ? null
            : () => _load(page: page.currentPage - 1),
        icon: const Icon(Icons.chevron_left),
      ),
      Text('${page.currentPage} / ${page.lastPage}'),
      IconButton(
        onPressed: page.currentPage >= page.lastPage || _loading
            ? null
            : () => _load(page: page.currentPage + 1),
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );

  Widget _message(String text, VoidCallback retry) => Card(
    child: ListTile(
      title: Text(text),
      trailing: IconButton(onPressed: retry, icon: const Icon(Icons.refresh)),
    ),
  );
}

String _date(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
