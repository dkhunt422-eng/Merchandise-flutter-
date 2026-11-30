import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormFieldState<String>>();
  late final TextEditingController _email;
  final _token = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _linkSent = false;
  bool _hidePassword = true;
  bool _hideConfirmation = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    _token.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _sendLink() async {
    if (_emailKey.currentState?.validate() != true) return;
    setState(() => _error = null);
    try {
      await context.read<AuthController>().requestPasswordReset(_email.text);
      if (mounted) setState(() => _linkSent = true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _reset() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _error = null);
    try {
      await context.read<AuthController>().resetPassword(
        email: _email.text,
        token: _token.text,
        password: _password.text,
        passwordConfirmation: _confirmation.text,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Password reset')),
      backgroundColor: const Color(0xFFF3F4F6),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                color: Theme.of(context).colorScheme.surface,
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(Icons.diamond_outlined, size: 38),
                        const SizedBox(height: 12),
                        const Text(
                          'Reset your password',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Request a reset link, then enter the token from the email.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: appMuted),
                        ),
                        const SizedBox(height: 22),
                        TextFormField(
                          key: _emailKey,
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            return RegExp(
                                  r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                ).hasMatch(email)
                                ? null
                                : 'Enter a valid email address.';
                          },
                          decoration: const InputDecoration(
                            labelText: 'Email address',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: auth.isBusy ? null : _sendLink,
                          icon: auth.isBusy
                              ? const SizedBox.square(
                                  dimension: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(Icons.mail_outline),
                          label: const Text('Send reset link'),
                        ),
                        if (_linkSent) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'If that account exists, a reset link has been sent. Copy the token after /password/reset/ in the link. In local development, the link is written to the Laravel log.',
                            style: TextStyle(color: Color(0xFF087B55)),
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            key: const Key('password-reset-token'),
                            controller: _token,
                            validator: (value) =>
                                (value?.trim().isEmpty ?? true)
                                ? 'Enter the reset token from the email.'
                                : null,
                            decoration: const InputDecoration(
                              labelText: 'Reset token',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('password-reset-new-password'),
                            controller: _password,
                            obscureText: _hidePassword,
                            autofillHints: const [AutofillHints.newPassword],
                            validator: (value) {
                              if ((value?.length ?? 0) < 12) {
                                return 'Use at least 12 characters.';
                              }
                              return null;
                            },
                            decoration: InputDecoration(
                              labelText: 'New password',
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('password-reset-confirmation'),
                            controller: _confirmation,
                            obscureText: _hideConfirmation,
                            autofillHints: const [AutofillHints.newPassword],
                            validator: (value) => value != _password.text
                                ? 'Passwords do not match.'
                                : null,
                            decoration: InputDecoration(
                              labelText: 'Confirm new password',
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _hideConfirmation = !_hideConfirmation,
                                ),
                                icon: Icon(
                                  _hideConfirmation
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: auth.isBusy ? null : _reset,
                            child: Text(
                              auth.isBusy ? 'Updating...' : 'Update password',
                            ),
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: TextStyle(color: Color(0xFFE64755)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
