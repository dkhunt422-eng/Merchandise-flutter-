import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:merchandise/core/auth/auth_controller.dart';
import 'package:merchandise/core/auth/auth_repository.dart';
import 'package:merchandise/core/auth/auth_user.dart';
import 'package:merchandise/core/auth/token_store.dart';
import 'package:merchandise/core/network/api_client.dart';
import 'package:merchandise/features/billing/bill_editor_screen.dart';
import 'package:merchandise/features/billing/sales_order_editor_screen.dart';
import 'package:merchandise/features/inventory/inventory_item.dart';
import 'package:merchandise/features/inventory/inventory_repository.dart';
import 'package:merchandise/features/parties/party.dart';
import 'package:merchandise/features/parties/party_directory_screen.dart';
import 'package:merchandise/features/production/production_screens.dart';
import 'package:merchandise/features/purchasing/purchases_screen.dart';
import 'package:merchandise/features/workforce/workforce_repository.dart';
import 'package:merchandise/features/workforce/workforce_screens.dart';

void main() {
  testWidgets('sales order form clears the system navigation inset', (
    tester,
  ) async {
    await _expectSafeScrollViewport(tester, const SalesOrderEditorScreen());
  });

  testWidgets('sales invoice form clears the system navigation inset', (
    tester,
  ) async {
    await _expectSafeScrollViewport(tester, const BillEditorScreen());
  });

  testWidgets('party form clears the system navigation inset', (tester) async {
    await _expectSafeScrollViewport(
      tester,
      const PartyFormScreen(kind: PartyKind.customer),
    );
  });

  testWidgets('purchase form clears the system navigation inset', (
    tester,
  ) async {
    await _expectSafeScrollViewport(tester, const PurchaseEditorScreen());
  });

  testWidgets('employee form clears the system navigation inset', (
    tester,
  ) async {
    await _expectSafeScrollViewport(tester, const EmployeeFormScreen());
  });

  testWidgets('leave form clears the system navigation inset', (tester) async {
    await _expectSafeScrollViewport(tester, const LeaveFormScreen());
  });

  testWidgets('production job form clears the system navigation inset', (
    tester,
  ) async {
    await _expectSafeScrollViewport(tester, const ProductionJobFormScreen());
  });
}

Future<void> _expectSafeScrollViewport(
  WidgetTester tester,
  Widget screen,
) async {
  final originalSize = tester.view.physicalSize;
  final originalDevicePixelRatio = tester.view.devicePixelRatio;
  final originalPadding = tester.view.padding;
  final originalViewPadding = tester.view.viewPadding;
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(bottom: 32);
  tester.view.viewPadding = const FakeViewPadding(bottom: 32);
  addTearDown(() {
    tester.view.physicalSize = originalSize;
    tester.view.devicePixelRatio = originalDevicePixelRatio;
    tester.view.padding = originalPadding;
    tester.view.viewPadding = originalViewPadding;
  });

  final tokens = TokenStore();
  final api = ApiClient(tokens);
  final auth = _TestAuthController(api, tokens);
  addTearDown(auth.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        Provider<InventoryRepository>.value(
          value: _EmptyInventoryRepository(api),
        ),
        Provider<WorkforceRepository>.value(value: WorkforceRepository(api)),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pump();

  final scrollable = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable &&
        widget.axisDirection == AxisDirection.down &&
        widget.restorationId != 'editable',
  );
  expect(scrollable, findsOneWidget);
  expect(tester.getRect(scrollable).bottom, lessThanOrEqualTo(868));
}

class _TestAuthController extends AuthController {
  _TestAuthController(ApiClient api, TokenStore tokens)
    : super(AuthRepository(api, tokens), tokens);

  @override
  AuthUser? get user => const AuthUser(
    id: 1,
    name: 'Test Admin',
    email: 'test@example.test',
    roles: [],
    permissions: {},
  );
}

class _EmptyInventoryRepository extends InventoryRepository {
  _EmptyInventoryRepository(super.api);

  @override
  Future<InventoryPage> list({
    String query = '',
    int page = 1,
    int perPage = 25,
  }) async => const InventoryPage(items: [], currentPage: 1, lastPage: 1);
}
