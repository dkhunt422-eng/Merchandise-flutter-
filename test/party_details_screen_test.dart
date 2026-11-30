import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:merchandise/core/auth/auth_controller.dart';
import 'package:merchandise/core/auth/auth_repository.dart';
import 'package:merchandise/core/auth/auth_user.dart';
import 'package:merchandise/core/auth/token_store.dart';
import 'package:merchandise/core/network/api_client.dart';
import 'package:merchandise/features/parties/party.dart';
import 'package:merchandise/features/parties/party_details_screen.dart';
import 'package:merchandise/features/parties/party_repository.dart';

void main() {
  testWidgets('customer profile shows authorized balance and invoice history', (
    tester,
  ) async {
    final tokens = TokenStore();
    final auth = _PartyAuthController(tokens);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: auth),
          Provider<PartyRepository>.value(value: _PartyRepository()),
        ],
        child: MaterialApp(
          home: PartyDetailsScreen(
            kind: PartyKind.customer,
            party: const PartyRecord(id: 4, name: 'Anita Jewellers'),
            onEdit: () async => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Anita Jewellers'), findsOneWidget);
    expect(find.text('Outstanding balance'), findsOneWidget);
    expect(find.text('Rs. 650.00'), findsOneWidget);
    expect(find.text('RS-INV-12'), findsOneWidget);
  });
}

class _PartyRepository extends PartyRepository {
  _PartyRepository() : super(ApiClient(TokenStore()));

  @override
  Future<PartyAccount> account(PartyKind kind, int id) async =>
      const PartyAccount(
        billing: {
          'bill_count': 1,
          'total_amount': '900.00',
          'paid_amount': '250.00',
          'outstanding_balance': '650.00',
          'payment_count': 1,
          'payment_total': '250.00',
        },
      );

  @override
  Future<PartyHistoryPage> history(
    PartyKind kind,
    int id, {
    required String type,
    int page = 1,
    int perPage = 20,
  }) async => const PartyHistoryPage(
    records: [
      {
        'bill_number': 'RS-INV-12',
        'billed_at': '2026-11-12',
        'total_amount': '900.00',
        'paid_amount': '250.00',
        'balance_due': '650.00',
        'status': 'partial',
      },
    ],
    currentPage: 1,
    lastPage: 1,
    total: 1,
  );
}

class _PartyAuthController extends AuthController {
  _PartyAuthController(TokenStore tokens)
    : super(AuthRepository(ApiClient(tokens), tokens), tokens);

  @override
  AuthUser? get user => const AuthUser(
    id: 1,
    name: 'Account User',
    email: 'user@example.test',
    roles: [],
    permissions: {'customers.view', 'bills.view'},
  );
}
