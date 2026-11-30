import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:merchandise/core/auth/auth_controller.dart';
import 'package:merchandise/core/auth/auth_repository.dart';
import 'package:merchandise/core/auth/auth_user.dart';
import 'package:merchandise/core/auth/token_store.dart';
import 'package:merchandise/core/network/api_client.dart';
import 'package:merchandise/features/inventory/inventory_item.dart';
import 'package:merchandise/features/inventory/inventory_repository.dart';
import 'package:merchandise/features/inventory/inventory_screen.dart';

void main() {
  testWidgets('inventory form viewport stops above system navigation', (
    tester,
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

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: _TestAuthController(),
          ),
          Provider<InventoryRepository>.value(
            value: _TestInventoryRepository(),
          ),
        ],
        child: const MaterialApp(home: AddItemScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(
      tester.getRect(find.byType(ListView)).bottom,
      lessThanOrEqualTo(868),
    );
  });
}

class _TestAuthController extends AuthController {
  _TestAuthController() : this._(TokenStore());

  _TestAuthController._(TokenStore tokens)
    : super(AuthRepository(ApiClient(tokens), tokens), tokens);

  @override
  AuthUser? get user => const AuthUser(
    id: 1,
    name: 'Test Admin',
    email: 'test@example.test',
    roles: [],
    permissions: {'inventory.rates.view'},
  );
}

class _TestInventoryRepository extends InventoryRepository {
  _TestInventoryRepository() : super(ApiClient(TokenStore()));

  @override
  Future<List<InventoryCategory>> categories() async => const [];
}
