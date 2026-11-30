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
  testWidgets('category manager creates, renames, and archives categories', (
    tester,
  ) async {
    final repository = _TestInventoryRepository();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: _TestAuthController({
              'inventory.view',
              'inventory.categories.manage',
            }),
          ),
          Provider<InventoryRepository>.value(value: repository),
        ],
        child: const MaterialApp(home: Scaffold(body: InventoryScreen())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Manage categories'));
    await tester.pumpAndSettle();

    expect(find.text('Fine silver'), findsOneWidget);

    await tester.tap(find.byTooltip('Add category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Jewellery');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Jewellery'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit category').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Finished goods');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Finished goods'), findsOneWidget);
    expect(find.text('Jewellery'), findsNothing);

    await tester.tap(find.byTooltip('Archive category').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Fine silver'), findsOneWidget);
    expect(find.text('Finished goods'), findsNothing);
  });
}

class _TestAuthController extends AuthController {
  _TestAuthController(Set<String> permissions)
    : this._(permissions, TokenStore());

  _TestAuthController._(this._permissions, TokenStore tokens)
    : super(AuthRepository(ApiClient(tokens), tokens), tokens);

  final Set<String> _permissions;

  @override
  AuthUser? get user => AuthUser(
    id: 1,
    name: 'Test Admin',
    email: 'test@example.test',
    roles: const [],
    permissions: _permissions,
  );
}

class _TestInventoryRepository extends InventoryRepository {
  _TestInventoryRepository() : super(ApiClient(TokenStore()));

  final List<InventoryCategory> _items = [
    const InventoryCategory(id: 1, name: 'Fine silver', slug: 'fine-silver'),
  ];
  int _nextId = 2;

  @override
  Future<InventoryPage> list({
    String query = '',
    int page = 1,
    int perPage = 25,
  }) async => const InventoryPage(items: [], currentPage: 1, lastPage: 1);

  @override
  Future<List<InventoryCategory>> categories() async => List.of(_items);

  @override
  Future<InventoryCategory> createCategory(String name) async {
    final category = InventoryCategory(
      id: _nextId++,
      name: name,
      slug: name.toLowerCase().replaceAll(' ', '-'),
    );
    _items.add(category);
    return category;
  }

  @override
  Future<InventoryCategory> updateCategory(int id, String name) async {
    final index = _items.indexWhere((category) => category.id == id);
    final category = InventoryCategory(
      id: id,
      name: name,
      slug: name.toLowerCase().replaceAll(' ', '-'),
    );
    _items[index] = category;
    return category;
  }

  @override
  Future<void> deleteCategory(int id) async {
    _items.removeWhere((category) => category.id == id);
  }
}
