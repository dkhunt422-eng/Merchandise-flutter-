import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:merchandise/core/auth/auth_controller.dart';
import 'package:merchandise/core/auth/auth_repository.dart';
import 'package:merchandise/core/auth/auth_user.dart';
import 'package:merchandise/core/auth/token_store.dart';
import 'package:merchandise/core/network/api_client.dart';
import 'package:merchandise/features/audit/audit_log_models.dart';
import 'package:merchandise/features/audit/audit_log_repository.dart';
import 'package:merchandise/features/audit/audit_logs_screen.dart';

void main() {
  testWidgets('audit screen shows events and sanitized detail payload', (
    tester,
  ) async {
    final tokens = TokenStore();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
            value: _AuditAuthController(tokens),
          ),
          Provider<AuditLogRepository>.value(value: _AuditRepository()),
        ],
        child: const MaterialApp(home: AuditLogsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CustomerController@store'), findsOneWidget);
    expect(find.textContaining('Admin User'), findsOneWidget);
    await tester.tap(find.text('CustomerController@store'));
    await tester.pumpAndSettle();

    expect(find.text('Audit event'), findsOneWidget);
    expect(find.textContaining('Anita Jewellers'), findsOneWidget);
    expect(find.textContaining('[redacted]'), findsOneWidget);
  });
}

class _AuditRepository extends AuditLogRepository {
  _AuditRepository() : super(ApiClient(TokenStore()));

  @override
  Future<AuditLogPage> list({
    String query = '',
    String? from,
    String? to,
    int page = 1,
  }) async => const AuditLogPage(
    records: [
      AuditLogRecord(
        id: 1,
        event: 'App\\Http\\Controllers\\Api\\CustomerController@store',
        method: 'POST',
        status: 201,
        createdAt: null,
        actor: {'id': 1, 'name': 'Admin User', 'email': 'admin@example.test'},
        route: 'api/v1/customers',
        subjectType: 'App\\Models\\Customer',
        subjectId: '12',
        ipAddress: '127.0.0.1',
        payload: {'name': 'Anita Jewellers', 'password': '[redacted]'},
      ),
    ],
    currentPage: 1,
    lastPage: 1,
    total: 1,
  );
}

class _AuditAuthController extends AuthController {
  _AuditAuthController(TokenStore tokens)
    : super(AuthRepository(ApiClient(tokens), tokens), tokens);

  @override
  AuthUser? get user => const AuthUser(
    id: 1,
    name: 'Admin User',
    email: 'admin@example.test',
    roles: ['admin'],
    permissions: {'audit_logs.view'},
  );
}
