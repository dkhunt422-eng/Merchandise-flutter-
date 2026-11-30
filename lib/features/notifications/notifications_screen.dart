import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import 'notification_models.dart';
import 'notification_repository.dart';

Color get _noticeInk => appInk;
Color get _noticeMuted => appMuted;
Color get _noticeLine => appLine;

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationPage? _page;
  String _status = 'all';
  String? _error;
  bool _loading = true;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await context.read<NotificationRepository>().list(
        status: _status,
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

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    if (!user.can('notifications.view')) {
      return const Scaffold(
        body: Center(
          child: Text('You do not have permission to view notifications.'),
        ),
      );
    }
    final records = _page?.records ?? const <NotificationRecord>[];
    final unread = records.where((record) => !record.isRead).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (unread > 0)
            TextButton.icon(
              onPressed: _working ? null : _markAllRead,
              icon: Icon(Icons.done_all),
              label: const Text('Mark all read'),
            ),
          if (records.any((record) => record.isRead))
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'clear') _clearRead();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'clear',
                  child: Text('Clear read notifications'),
                ),
              ],
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(page: _page?.currentPage ?? 1),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Show',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'all',
                  child: Text('All notifications'),
                ),
                DropdownMenuItem(value: 'unread', child: Text('Unread')),
                DropdownMenuItem(value: 'read', child: Text('Read')),
              ],
              onChanged: (value) {
                setState(() => _status = value ?? 'all');
                _load();
              },
            ),
            const SizedBox(height: 14),
            if (_loading && _page == null)
              const Padding(
                padding: EdgeInsets.all(42),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _page == null)
              _errorCard(_error!, _load)
            else if (records.isEmpty)
              _emptyState()
            else ...[
              for (final record in records) _card(record),
              if ((_page?.lastPage ?? 1) > 1) _pagination(),
              if (_error != null) _errorCard(_error!, _load),
            ],
            if (_loading && _page != null)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_working) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }

  Widget _card(NotificationRecord record) {
    final color = _color(record.type);
    return Card(
      color: record.isRead
          ? Theme.of(context).colorScheme.surface
          : Theme.of(context).colorScheme.surfaceContainerHighest,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: _noticeLine),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: .12),
              child: Icon(_icon(record.type), color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          record.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _noticeInk,
                          ),
                        ),
                      ),
                      if (!record.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2864FF),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    record.message,
                    style: TextStyle(color: _noticeMuted, height: 1.35),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _time(record.createdAt),
                    style: TextStyle(color: _noticeMuted, fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (!record.isRead)
                        TextButton(
                          onPressed: _working ? null : () => _markRead(record),
                          child: const Text('Mark read'),
                        ),
                      TextButton(
                        onPressed: _working ? null : () => _dismiss(record),
                        child: const Text('Dismiss'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 46, horizontal: 18),
    child: Column(
      children: [
        Icon(Icons.notifications_none_rounded, size: 54, color: _noticeMuted),
        const SizedBox(height: 14),
        const Text(
          'You’re all caught up',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 7),
        Text(
          _status == 'unread'
              ? 'There are no unread notifications.'
              : 'No notifications have been sent to your account.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _noticeMuted),
        ),
      ],
    ),
  );

  Widget _pagination() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        onPressed: _page!.currentPage <= 1
            ? null
            : () => _load(page: _page!.currentPage - 1),
        icon: Icon(Icons.chevron_left),
      ),
      Text('${_page!.currentPage} / ${_page!.lastPage}'),
      IconButton(
        onPressed: _page!.currentPage >= _page!.lastPage
            ? null
            : () => _load(page: _page!.currentPage + 1),
        icon: Icon(Icons.chevron_right),
      ),
    ],
  );

  Widget _errorCard(String message, VoidCallback retry) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFE64755)),
          ),
          TextButton(onPressed: retry, child: const Text('Retry')),
        ],
      ),
    ),
  );

  Future<void> _markRead(NotificationRecord record) async {
    final repository = context.read<NotificationRepository>();
    await _perform(() => repository.markRead(record.id));
  }

  Future<void> _markAllRead() async {
    final repository = context.read<NotificationRepository>();
    await _perform(repository.markAllRead);
  }

  Future<void> _dismiss(NotificationRecord record) async {
    final repository = context.read<NotificationRepository>();
    await _perform(() => repository.dismiss(record.id));
  }

  Future<void> _clearRead() async {
    final repository = context.read<NotificationRepository>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear read notifications?'),
        content: const Text(
          'This permanently removes read notifications from your list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _perform(repository.clearRead);
  }

  Future<void> _perform(Future<void> Function() action) async {
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) await _load(page: _page?.currentPage ?? 1);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Color _color(String type) => switch (type) {
    'success' || 'production' => const Color(0xFF00A879),
    'warning' || 'inventory' || 'leave' => const Color(0xFFFF9800),
    'error' || 'finance' => const Color(0xFFE64755),
    _ => const Color(0xFF2864FF),
  };

  IconData _icon(String type) => switch (type) {
    'success' || 'production' => Icons.check_circle_outline,
    'warning' || 'inventory' => Icons.warning_amber_rounded,
    'leave' => Icons.event_note_outlined,
    'finance' => Icons.payments_outlined,
    'error' => Icons.error_outline,
    _ => Icons.info_outline,
  };

  String _time(DateTime? value) =>
      value?.toLocal().toString().split('.').first ?? '';
}
