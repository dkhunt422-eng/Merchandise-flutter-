import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../inventory/inventory_screen.dart';
import 'dashboard_repository.dart';
import 'dashboard_summary.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onOpen});
  final void Function(Widget) onOpen;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardSummary? _summary;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final summary = await context.read<DashboardRepository>().summary();
      if (!mounted) return;
      setState(() {
        _summary = summary;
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
    final actions = <Widget>[
      if (user.can('inventory.create'))
        _actionRow(
          context,
          Icons.add_box_outlined,
          'Add Inventory Item',
          'Register new stock',
          () => widget.onOpen(const AddItemScreen()),
        ),
    ];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back, ${user.name}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'merchandise',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Overview from your business records.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_loading && _summary == null)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && _summary == null)
            surface(
              child: Column(
                children: [
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            )
          else ...[
            sectionTitle('Business summary'),
            LayoutBuilder(
              builder: (context, constraints) => GridView.count(
                crossAxisCount: constraints.maxWidth >= 700 ? 3 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  _metric(
                    'Inventory Items',
                    '${_summary?.inventoryItemCount ?? 0}',
                    Icons.inventory_2_outlined,
                    blue,
                  ),
                  _metric(
                    'Low Stock Items',
                    '${_summary?.lowStockItemCount ?? 0}',
                    Icons.warning_amber_rounded,
                    orange,
                  ),
                  _metric(
                    'Net Weight on Hand',
                    '${_summary?.netWeightOnHandG ?? '0.000'} g',
                    Icons.scale_outlined,
                    green,
                  ),
                  _metric(
                    'Active Production Jobs',
                    '${_summary?.activeProductionJobs ?? 0}',
                    Icons.factory_outlined,
                    blue,
                  ),
                  _metric(
                    'Completed This Month',
                    '${_summary?.completedJobsThisMonth ?? 0}',
                    Icons.task_alt_outlined,
                    green,
                  ),
                  if (user.can('employees.view'))
                    _metric(
                      'Active Employees',
                      '${_summary?.activeEmployeeCount ?? 0}',
                      Icons.people_outline_rounded,
                      blue,
                    ),
                  if (user.can('leaves.approve'))
                    _metric(
                      'Pending Leave Requests',
                      '${_summary?.pendingLeaveCount ?? 0}',
                      Icons.event_note_outlined,
                      orange,
                    ),
                  if (user.can('finance.view')) ...[
                    _metric(
                      'Receivables',
                      '₹${_summary?.receivables ?? '0.00'}',
                      Icons.call_received_outlined,
                      green,
                    ),
                    _metric(
                      'Supplier Payables',
                      '₹${_summary?.payables ?? '0.00'}',
                      Icons.call_made_outlined,
                      orange,
                    ),
                    _metric(
                      'Sales This Month',
                      '₹${_summary?.salesThisMonth ?? '0.00'}',
                      Icons.receipt_long_outlined,
                      blue,
                    ),
                    _metric(
                      'Purchases This Month',
                      '₹${_summary?.purchasesThisMonth ?? '0.00'}',
                      Icons.shopping_bag_outlined,
                      blue,
                    ),
                  ],
                  if (user.can('notifications.view'))
                    _metric(
                      'Unread Notifications',
                      '${_summary?.unreadNotificationCount ?? 0}',
                      Icons.notifications_none_rounded,
                      orange,
                    ),
                ],
              ),
            ),
            if (user.can('inventory.view') ||
                user.can('finance.view') ||
                user.can('bills.view') ||
                user.can('purchases.view') ||
                user.can('expenses.view')) ...[
              const SizedBox(height: 24),
              sectionTitle('Recent transactions'),
              surface(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _summary!.recentTransactions.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          'No recent transactions yet.',
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          for (
                            var index = 0;
                            index < _summary!.recentTransactions.length;
                            index++
                          ) ...[
                            if (index > 0)
                              Divider(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                                height: 1,
                              ),
                            _transactionRow(
                              _summary!.recentTransactions[index],
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 24),
            sectionTitle('Quick Actions'),
            surface(
              child: Column(
                children: [
                  for (var index = 0; index < actions.length; index++) ...[
                    if (index > 0)
                      Divider(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    actions[index],
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _metric(String label, String value, IconData icon, Color color) =>
      surface(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 23),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );

  Widget _transactionRow(DashboardTransaction transaction) => Material(
    color: Colors.transparent,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(switch (transaction.type) {
        'stock_movement' => Icons.inventory_2_outlined,
        'sales_invoice' => Icons.receipt_long_outlined,
        'purchase_receipt' ||
        'supplier_payment' ||
        'expense' => Icons.payments_outlined,
        'customer_payment' => Icons.call_received_outlined,
        _ => Icons.swap_horiz_rounded,
      }, color: blue),
      title: Text(
        transaction.itemName,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      subtitle: Text(
        [
          transaction.type.replaceAll('_', ' '),
          transaction.details,
          transaction.createdAt?.toLocal().toString().split('.').first ?? '',
        ].where((value) => value.isNotEmpty).join(' - '),
        style: TextStyle(
          fontSize: 11,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: transaction.amount != null
          ? Text(
              '${String.fromCharCode(0x20B9)}${transaction.amount}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            )
          : transaction.netWeightDeltaG != null
          ? Text(
              '${transaction.netWeightDeltaG} g',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            )
          : null,
    ),
  );

  Widget _actionRow(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) => Material(
    color: Colors.transparent,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: blue),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 12,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    ),
  );
}
