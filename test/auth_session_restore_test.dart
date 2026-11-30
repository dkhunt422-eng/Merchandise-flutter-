import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:merchandise/core/auth/auth_controller.dart';
import 'package:merchandise/core/auth/auth_repository.dart';
import 'package:merchandise/core/auth/token_store.dart';
import 'package:merchandise/core/network/api_client.dart';
import 'package:merchandise/features/auth/login_screen.dart';

void main() {
  test('temporary API failure keeps the token and allows session retry', () async {
    final tokens = _MemoryTokenStore('saved-session-token');
    final api = ApiClient(tokens);
    final adapter = _ResponseAdapter(503, '{"message":"API unavailable"}');
    api.dio.httpClientAdapter = adapter;
    final auth = AuthController(AuthRepository(api, tokens), tokens);

    await auth.restoreSession();

    expect(auth.status, AuthStatus.signedOut);
    expect(auth.canRetrySession, isTrue);
    expect(auth.error, 'API unavailable');
    expect(tokens.value, 'saved-session-token');
    expect(tokens.clearCount, 0);

    adapter.statusCode = 200;
    adapter.body = '''
      {"data":{"id":7,"name":"Raj Silver Admin","email":"admin@rajsilver.local",
      "roles":[{"slug":"admin"}],"permissions":["dashboard.view"]}}
    ''';

    await auth.restoreSession();

    expect(auth.status, AuthStatus.signedIn);
    expect(auth.canRetrySession, isFalse);
    expect(auth.user?.id, 7);
    expect(tokens.value, 'saved-session-token');
  });

  test('unauthorized saved token is cleared instead of offered for retry', () async {
    final tokens = _MemoryTokenStore('expired-session-token');
    final api = ApiClient(tokens);
    api.dio.httpClientAdapter = _ResponseAdapter(
      401,
      '{"message":"Unauthenticated."}',
    );
    final auth = AuthController(AuthRepository(api, tokens), tokens);

    await auth.restoreSession();

    expect(auth.status, AuthStatus.signedOut);
    expect(auth.canRetrySession, isFalse);
    expect(tokens.value, isNull);
    expect(tokens.clearCount, 1);
  });

  testWidgets('login exposes a retry action after a temporary API failure', (
    tester,
  ) async {
    final tokens = _MemoryTokenStore('saved-session-token');
    final api = ApiClient(tokens);
    final auth = _RetryableAuthController(AuthRepository(api, tokens), tokens);
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: auth,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    expect(find.text('Retry connection'), findsOneWidget);
    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Retry connection'),
    );
    expect(button.onPressed, isNotNull);
  });
}

class _RetryableAuthController extends AuthController {
  _RetryableAuthController(super.repository, super.tokens);

  @override
  bool get canRetrySession => true;

  @override
  String? get error => 'API unavailable';
}

class _MemoryTokenStore extends TokenStore {
  _MemoryTokenStore(this.value);

  String? value;
  int clearCount = 0;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async {
    value = token;
  }

  @override
  Future<void> clear() async {
    clearCount++;
    value = null;
  }
}

class _ResponseAdapter implements HttpClientAdapter {
  _ResponseAdapter(this.statusCode, this.body);

  int statusCode;
  String body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    body,
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}
