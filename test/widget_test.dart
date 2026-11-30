import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:merchandise/core/auth/auth_controller.dart';
import 'package:merchandise/core/auth/auth_repository.dart';
import 'package:merchandise/core/auth/auth_user.dart';
import 'package:merchandise/core/auth/token_store.dart';
import 'package:merchandise/core/network/api_client.dart';
import 'package:merchandise/core/theme/app_colors.dart';
import 'package:merchandise/core/widgets/app_widgets.dart';
import 'package:merchandise/features/auth/login_screen.dart';
import 'package:merchandise/features/billing/bill_editor_screen.dart';
import 'package:merchandise/features/dashboard/dashboard_repository.dart';
import 'package:merchandise/features/dashboard/dashboard_screen.dart';
import 'package:merchandise/features/dashboard/dashboard_summary.dart';
import 'package:merchandise/features/finance/finance_models.dart';
import 'package:merchandise/features/finance/finance_repository.dart';
import 'package:merchandise/features/finance/finance_screen.dart';
import 'package:merchandise/features/inventory/inventory_item.dart';
import 'package:merchandise/features/inventory/inventory_repository.dart';
import 'package:merchandise/features/inventory/inventory_screen.dart';
import 'package:merchandise/features/workforce/workforce_repository.dart';
import 'package:merchandise/features/parties/party.dart';
import 'package:merchandise/features/parties/party_directory_screen.dart';
import 'package:merchandise/features/purchasing/purchases_screen.dart';
import 'package:merchandise/features/workforce/workforce_models.dart';
import 'package:merchandise/features/workforce/workforce_screens.dart';
import 'package:merchandise/main.dart' as app;

void main() {
  test('shared feature palette follows the selected brightness', () {
    setAppColorMode(Brightness.dark);
    expect(appInk, const Color(0xFFF1F3F6));
    expect(appMuted, const Color(0xFFADB5C2));
    expect(appLine, const Color(0xFF454B56));

    setAppColorMode(Brightness.light);
    expect(appInk, ink);
    expect(appMuted, muted);
    expect(appLine, line);
  });

  testWidgets('shared surfaces use the selected Material theme', (
    tester,
  ) async {
    final darkSurface = ThemeData.dark().colorScheme.surface;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: ThemeMode.dark,
        home: Scaffold(body: surface(child: const Text('Theme surface'))),
      ),
    );

    final container = tester.widget<Container>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).borderRadius != null,
      ),
    );
    expect((container.decoration! as BoxDecoration).color, darkSurface);
  });

  testWidgets('app shell uses a navigation rail on tablet widths', (
    tester,
  ) async {
    final originalSize = tester.view.physicalSize;
    final originalDevicePixelRatio = tester.view.devicePixelRatio;
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.physicalSize = originalSize;
      tester.view.devicePixelRatio = originalDevicePixelRatio;
    });

    final tokens = TokenStore();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: _TestAuthController(permissions: {'dashboard.view'}),
          ),
          Provider<DashboardRepository>.value(
            value: _TestDashboardRepository(tokens),
          ),
        ],
        child: const MaterialApp(home: app.AppShell()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Menu'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Help & support'), findsOneWidget);
  });

  testWidgets('sign in form requires a valid email and password', (
    tester,
  ) async {
    final tokens = TokenStore();
    final controller = AuthController(
      AuthRepository(ApiClient(tokens), tokens),
      tokens,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: controller,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.tap(find.text('Sign In'));
    await tester.pump();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets('dashboard shows record summaries without silver-rate data', (
    tester,
  ) async {
    final tokens = TokenStore();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: _TestAuthController(permissions: {'dashboard.view'}),
          ),
          Provider<DashboardRepository>.value(
            value: _TestDashboardRepository(tokens),
          ),
        ],
        child: MaterialApp(home: DashboardScreen(onOpen: (_) {})),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Inventory Items'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.textContaining('silver rate'), findsNothing);
  });

  testWidgets('dashboard renders recent financial transactions', (
    tester,
  ) async {
    final tokens = TokenStore();
    final repository = _TestDashboardRepository(
      tokens,
      recentTransactions: const [
        DashboardTransaction(
          id: 'expense:9',
          type: 'expense',
          itemName: 'Workshop electricity',
          details: 'utilities',
          amount: '125.00',
          createdAt: null,
        ),
      ],
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: _TestAuthController(
              permissions: {'dashboard.view', 'finance.view'},
            ),
          ),
          Provider<DashboardRepository>.value(value: repository),
        ],
        child: MaterialApp(home: DashboardScreen(onOpen: (_) {})),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1800));
    await tester.pumpAndSettle();

    expect(find.text('Recent transactions'), findsOneWidget);
    expect(find.text('Workshop electricity'), findsOneWidget);
    expect(find.text('expense - utilities'), findsOneWidget);
  });

  testWidgets('dashboard shows an empty state for recent transactions', (
    tester,
  ) async {
    final tokens = TokenStore();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: _TestAuthController(
              permissions: {'dashboard.view', 'inventory.view'},
            ),
          ),
          Provider<DashboardRepository>.value(
            value: _TestDashboardRepository(tokens),
          ),
        ],
        child: MaterialApp(home: DashboardScreen(onOpen: (_) {})),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1800));
    await tester.pumpAndSettle();

    expect(find.text('No recent transactions yet.'), findsOneWidget);
  });

  testWidgets('inventory displays its empty state when no records exist', (
    tester,
  ) async {
    final tokens = TokenStore();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: _TestAuthController(permissions: {'inventory.view'}),
          ),
          Provider<InventoryRepository>.value(
            value: _TestInventoryRepository(tokens),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: InventoryScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No inventory items found.'), findsOneWidget);
  });

  testWidgets('customer form requires a name', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: PartyFormScreen(kind: PartyKind.customer)),
    );

    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a name.'), findsOneWidget);
  });

  testWidgets('employee form requires employee code and name', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: _TestAuthController(),
        child: const MaterialApp(home: EmployeeFormScreen()),
      ),
    );

    await tester.tap(find.text('Save employee'));
    await tester.pumpAndSettle();

    expect(find.text('This field is required.'), findsNWidgets(2));
  });

  testWidgets('leave request form requires a reason', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: _TestAuthController(),
        child: const MaterialApp(home: LeaveFormScreen()),
      ),
    );

    await tester.tap(find.text('Submit request'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a reason.'), findsOneWidget);
  });

  testWidgets('leave-only account can open its leave inbox', (tester) async {
    final tokens = TokenStore();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: _TestAuthController(
              permissions: {'leaves.view', 'leaves.apply'},
            ),
          ),
          Provider<WorkforceRepository>.value(
            value: _TestWorkforceRepository(tokens),
          ),
        ],
        child: const MaterialApp(home: app.AppShell()),
      ),
    );

    await tester.tap(find.text('My leave requests'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(find.text('Leave Requests'), findsOneWidget);
    expect(
      find.text('You do not have permission to view workforce records.'),
      findsNothing,
    );
  });

  testWidgets('sales bill form requires a selected customer', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BillEditorScreen()));

    await tester.ensureVisible(find.text('Save invoice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save invoice'));
    await tester.pump();

    expect(find.text('Select a customer from the results.'), findsOneWidget);
  });

  testWidgets('purchase form requires a selected supplier', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PurchaseEditorScreen()));

    await tester.ensureVisible(find.text('Record goods received'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record goods received'));
    await tester.pump();

    expect(find.text('Select a supplier from the results.'), findsOneWidget);
  });

  testWidgets('draft purchase order explains that stock waits for receipt', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PurchaseEditorScreen(initialOrderStatus: 'draft'),
      ),
    );

    expect(find.text('Create purchase order'), findsOneWidget);
    expect(
      find.text(
        'The server calculates the order total. Inventory changes only when the supplier order is received.',
      ),
      findsOneWidget,
    );
    expect(find.text('Save draft order'), findsOneWidget);
  });

  testWidgets('finance history searches and filters API transactions', (
    tester,
  ) async {
    final originalSize = tester.view.physicalSize;
    final originalDevicePixelRatio = tester.view.devicePixelRatio;
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.physicalSize = originalSize;
      tester.view.devicePixelRatio = originalDevicePixelRatio;
    });

    final repository = _TestFinanceRepository(TokenStore());
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: _TestAuthController(
              permissions: {'finance.view', 'bills.view'},
            ),
          ),
          Provider<FinanceRepository>.value(value: repository),
        ],
        child: const MaterialApp(home: FinanceOverviewScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Transaction history'), findsOneWidget);
    expect(find.text('From date'), findsOneWidget);
    await tester.ensureVisible(find.text('Anita Jewellers'));
    expect(find.text('Anita Jewellers'), findsOneWidget);

    final search = find.widgetWithText(
      TextField,
      'Search payments and expenses',
    );
    await tester.ensureVisible(search);
    await tester.enterText(search, 'Anita');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(repository.lastQuery, 'Anita');

    final direction = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(direction);
    await tester.tap(direction);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Income').last);
    await tester.pumpAndSettle();
    expect(repository.lastDirection, 'income');

    await tester.ensureVisible(find.text('From date'));
    await tester.tap(find.text('From date'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('15').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(repository.lastFrom, endsWith('-15'));
  });
}

class _TestAuthController extends AuthController {
  _TestAuthController({Set<String> permissions = const {}})
    : this._(TokenStore(), permissions);

  _TestAuthController._(TokenStore tokens, this._permissions)
    : super(AuthRepository(ApiClient(tokens), tokens), tokens);

  final Set<String> _permissions;

  @override
  AuthUser? get user => AuthUser(
    id: 1,
    name: 'Test Admin',
    email: 'test@example.test',
    roles: [],
    permissions: _permissions,
  );
}

class _TestWorkforceRepository extends WorkforceRepository {
  _TestWorkforceRepository(TokenStore tokens) : super(ApiClient(tokens));

  @override
  Future<List<LeaveRecord>> leaves({String? status}) async => const [];
}

class _TestDashboardRepository extends DashboardRepository {
  _TestDashboardRepository(
    TokenStore tokens, {
    this.recentTransactions = const [],
  }) : super(ApiClient(tokens));

  final List<DashboardTransaction> recentTransactions;

  @override
  Future<DashboardSummary> summary() async => DashboardSummary(
    inventoryItemCount: 5,
    lowStockItemCount: 1,
    netWeightOnHandG: '245.500',
    activeProductionJobs: 2,
    completedJobsThisMonth: 3,
    recentTransactions: recentTransactions,
  );
}

class _TestInventoryRepository extends InventoryRepository {
  _TestInventoryRepository(TokenStore tokens) : super(ApiClient(tokens));

  @override
  Future<InventoryPage> list({
    String query = '',
    int page = 1,
    int perPage = 25,
  }) async => const InventoryPage(items: [], currentPage: 1, lastPage: 1);
}

class _TestFinanceRepository extends FinanceRepository {
  _TestFinanceRepository(TokenStore tokens) : super(ApiClient(tokens));

  String? lastQuery;
  String? lastDirection;
  String? lastFrom;
  String? lastTo;

  @override
  Future<FinanceSummary> summary() async => const FinanceSummary(
    receivables: '100.00',
    payables: '0.00',
    salesThisMonth: '100.00',
    purchasesThisMonth: '0.00',
    customerPaymentsThisMonth: '100.00',
    supplierPaymentsThisMonth: '0.00',
    expensesThisMonth: '0.00',
  );

  @override
  Future<ExpensePage> expenses({String query = '', int page = 1}) async =>
      const ExpensePage(records: [], currentPage: 1, lastPage: 1);

  @override
  Future<FinanceTransactionPage> transactions({
    String query = '',
    String? direction,
    String? from,
    String? to,
    int page = 1,
  }) async {
    lastQuery = query;
    lastDirection = direction;
    lastFrom = from;
    lastTo = to;
    return const FinanceTransactionPage(
      records: [
        FinanceTransaction(
          id: 'customer_payment:1',
          sourceType: 'customer_payment',
          direction: 'income',
          occurredAt: null,
          amount: '100.00',
          paymentMethod: 'upi',
          description: 'Invoice payment',
          partyName: 'Anita Jewellers',
        ),
      ],
      currentPage: 1,
      lastPage: 1,
      total: 1,
    );
  }
}
