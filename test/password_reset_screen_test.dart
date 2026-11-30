import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:merchandise/core/auth/auth_controller.dart';
import 'package:merchandise/core/auth/auth_repository.dart';
import 'package:merchandise/core/auth/token_store.dart';
import 'package:merchandise/core/network/api_client.dart';
import 'package:merchandise/features/auth/password_reset_screen.dart';

void main() {
  testWidgets('password reset requests a link and submits the reset token', (
    tester,
  ) async {
    final auth = _PasswordResetAuthController();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: auth,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const PasswordResetScreen(
                      initialEmail: 'reset@example.test',
                    ),
                  ),
                ),
                child: const Text('Open reset'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();

    expect(auth.requestedEmail, 'reset@example.test');
    expect(find.byKey(const Key('password-reset-token')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('password-reset-token')),
      'valid-reset-token',
    );
    await tester.enterText(
      find.byKey(const Key('password-reset-new-password')),
      'A much longer password 2026',
    );
    await tester.enterText(
      find.byKey(const Key('password-reset-confirmation')),
      'A much longer password 2026',
    );
    await tester.ensureVisible(find.text('Update password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update password'));
    await tester.pumpAndSettle();

    expect(auth.resetEmail, 'reset@example.test');
    expect(auth.resetToken, 'valid-reset-token');
    expect(auth.resetPasswordValue, 'A much longer password 2026');
    expect(find.text('Open reset'), findsOneWidget);
  });
}

class _PasswordResetAuthController extends AuthController {
  _PasswordResetAuthController() : this._(TokenStore());

  _PasswordResetAuthController._(TokenStore tokens)
    : super(AuthRepository(ApiClient(tokens), tokens), tokens);

  String? requestedEmail;
  String? resetEmail;
  String? resetToken;
  String? resetPasswordValue;

  @override
  Future<void> requestPasswordReset(String email) async {
    requestedEmail = email;
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) async {
    resetEmail = email;
    resetToken = token;
    resetPasswordValue = password;
  }
}
