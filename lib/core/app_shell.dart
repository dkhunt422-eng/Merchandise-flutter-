import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'auth/auth_controller.dart';
import '../features/audit/audit_logs_screen.dart';
import '../features/billing/sales_bills_screen.dart';
import '../features/billing/sales_orders_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/finance/finance_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../features/menu/help_screen.dart';
import '../features/menu/menu_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/parties/party.dart';
import '../features/parties/party_directory_screen.dart';
import '../features/production/production_screens.dart';
import '../features/purchasing/purchases_screen.dart';
import '../features/reports/reports_screen.dart' as reports;
import '../features/settings/settings_screen.dart';
import '../features/workforce/workforce_screens.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialPage = 0});
  final int initialPage;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int selected;

  @override
  void initState() {
    super.initState();
    selected = widget.initialPage;
  }

  void go(int index) => setState(() => selected = index);

  void openPage(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    final destinations = <_ShellDestination>[
      if (user.can('dashboard.view'))
        _ShellDestination(
          'Dashboard',
          Icons.grid_view_rounded,
          'Home',
          () => DashboardScreen(onOpen: openPage),
        ),
      if (user.can('inventory.view'))
        _ShellDestination(
          'Inventory',
          Icons.inventory_2_outlined,
          'Inventory',
          () => const InventoryScreen(),
        ),
      if (user.can('production.view'))
        _ShellDestination(
          'Production',
          Icons.factory_outlined,
          'Production',
          () => const ProductionJobsScreen(),
        ),
      if (user.can('employees.view') || user.can('attendance.view'))
        _ShellDestination(
          'Workforce',
          Icons.people_outline_rounded,
          'Team',
          () => const EmployeeDirectoryScreen(),
        ),
      _ShellDestination(
        'Menu',
        Icons.menu_rounded,
        'Menu',
        () => MenuScreen(
          sections: [
            MenuSectionData('Sales & accounts', [
              if (user.can('sales_orders.view'))
                MenuEntryData(
                  'Sales orders',
                  Icons.shopping_bag_outlined,
                  () => openPage(const SalesOrdersScreen()),
                ),
              if (user.can('bills.view'))
                MenuEntryData(
                  'Invoices',
                  Icons.receipt_long_outlined,
                  () => openPage(const SalesBillsScreen()),
                ),
              if (user.can('purchases.view'))
                MenuEntryData(
                  'Purchases',
                  Icons.inventory_outlined,
                  () => openPage(const PurchasesScreen()),
                ),
              if (user.can('customers.view'))
                MenuEntryData(
                  'Customers',
                  Icons.people_outline_rounded,
                  () => openPage(
                    const PartyDirectoryScreen(kind: PartyKind.customer),
                  ),
                ),
              if (user.can('suppliers.view'))
                MenuEntryData(
                  'Suppliers',
                  Icons.local_shipping_outlined,
                  () => openPage(
                    const PartyDirectoryScreen(kind: PartyKind.supplier),
                  ),
                ),
              if (user.can('finance.view'))
                MenuEntryData(
                  'Finance & expenses',
                  Icons.account_balance_wallet_outlined,
                  () => openPage(const FinanceOverviewScreen()),
                ),
            ]),
            MenuSectionData('Operations & reports', [
              if (user.can('production.view'))
                MenuEntryData(
                  'Production jobs',
                  Icons.factory_outlined,
                  () => openPage(const ProductionJobsScreen()),
                ),
              if (user.can('employees.view') ||
                  user.can('attendance.view') ||
                  user.can('leaves.view'))
                MenuEntryData(
                  user.can('employees.view') || user.can('attendance.view')
                      ? 'Workforce, attendance & leave'
                      : 'My leave requests',
                  Icons.badge_outlined,
                  () => openPage(
                    user.can('employees.view') || user.can('attendance.view')
                        ? const EmployeeDirectoryScreen()
                        : const LeaveManagementScreen(),
                  ),
                ),
              if (user.can('reports.view'))
                MenuEntryData(
                  'Reports',
                  Icons.bar_chart_rounded,
                  () => openPage(const reports.ReportsScreen()),
                ),
            ]),
            MenuSectionData('System', [
              if (user.can('notifications.view'))
                MenuEntryData(
                  'Notifications',
                  Icons.notifications_none_rounded,
                  () => openPage(const NotificationsScreen()),
                ),
              if (user.can('audit_logs.view'))
                MenuEntryData(
                  'Audit history',
                  Icons.history_rounded,
                  () => openPage(const AuditLogsScreen()),
                ),
              if (user.can('settings.view') || user.can('settings.manage'))
                MenuEntryData(
                  'Settings & permissions',
                  Icons.settings_outlined,
                  () => openPage(const SettingsScreen()),
                ),
              MenuEntryData(
                'Help & support',
                Icons.help_outline_rounded,
                () => openPage(const HelpScreen()),
              ),
            ]),
          ],
          onSignOut: () => context.read<AuthController>().signOut(),
        ),
      ),
    ];
    final activeIndex = selected.clamp(0, destinations.length - 1).toInt();
    final screens = destinations
        .map((destination) => destination.build())
        .toList();
    final wideLayout = MediaQuery.sizeOf(context).width >= 840;
    final showRail = wideLayout && destinations.length > 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              AppHeader(
                title: destinations[activeIndex].title,
                onNotifications: user.can('notifications.view')
                    ? () => openPage(const NotificationsScreen())
                    : null,
              ),
              Expanded(
                child: Row(
                  children: [
                    if (showRail) ...[
                      NavigationRail(
                        selectedIndex: activeIndex,
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        indicatorColor: const Color(0xFFEAF0FF),
                        labelType: NavigationRailLabelType.all,
                        onDestinationSelected: go,
                        destinations: destinations
                            .map(
                              (destination) => NavigationRailDestination(
                                icon: Icon(destination.icon),
                                label: Text(destination.label),
                              ),
                            )
                            .toList(),
                      ),
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ],
                    Expanded(
                      child: IndexedStack(
                        index: activeIndex,
                        children: screens,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: !wideLayout && destinations.length > 1
            ? NavigationBar(
                selectedIndex: activeIndex,
                backgroundColor: Theme.of(context).colorScheme.surface,
                indicatorColor: const Color(0xFFEAF0FF),
                height: 73,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: go,
                destinations: destinations
                    .map(
                      (destination) => NavigationDestination(
                        icon: Icon(destination.icon),
                        label: destination.label,
                      ),
                    )
                    .toList(),
              )
            : null,
      ),
    );
  }
}

class _ShellDestination {
  const _ShellDestination(this.title, this.icon, this.label, this.build);
  final String title;
  final IconData icon;
  final String label;
  final Widget Function() build;
}

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    required this.onNotifications,
  });
  final String title;
  final VoidCallback? onNotifications;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          if (onNotifications != null)
            IconButton(
              onPressed: onNotifications,
              icon: Icon(
                Icons.notifications_none_rounded,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                size: 26,
              ),
            ),
        ],
      ),
    );
  }
}
