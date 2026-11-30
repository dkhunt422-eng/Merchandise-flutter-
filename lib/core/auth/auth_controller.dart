import 'package:flutter/foundation.dart';

import '../network/api_exception.dart';
import 'auth_repository.dart';
import 'auth_user.dart';
import 'token_store.dart';

enum AuthStatus { initializing, signedOut, signedIn }

class AuthController extends ChangeNotifier {
  AuthController(this._repository, this._tokens);

  final AuthRepository _repository;
  final TokenStore _tokens;

  AuthStatus _status = AuthStatus.initializing;
  AuthUser? _user;
  bool _busy = false;
  bool _canRetrySession = false;
  String? _error;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  bool get isBusy => _busy;
  bool get canRetrySession => _canRetrySession;
  String? get error => _error;

  Future<void> restoreSession() async {
    if (_busy) return;
    _error = null;
    _setBusy(true);
    try {
      final token = await _tokens.read();
      if (token == null || token.isEmpty) {
        _user = null;
        _canRetrySession = false;
        _status = AuthStatus.signedOut;
        return;
      }
      _user = await _repository.currentUser();
      _status = AuthStatus.signedIn;
      _canRetrySession = false;
    } on ApiException catch (error) {
      _user = null;
      _status = AuthStatus.signedOut;
      if (error.statusCode == 401) {
        await _tokens.clear();
        _canRetrySession = false;
        _error = 'Your saved session expired. Please sign in again.';
      } else {
        _error = error.message;
        _canRetrySession = true;
      }
    } catch (_) {
      _user = null;
      _status = AuthStatus.signedOut;
      _error =
          'Could not restore the saved session. Check that the API is reachable, then retry.';
      _canRetrySession = true;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> signIn(String email, String password) async {
    _error = null;
    _canRetrySession = false;
    _setBusy(true);
    try {
      final session = await _repository.login(
        email: email.trim(),
        password: password,
      );
      _user = session.user;
      _status = AuthStatus.signedIn;
      _error = null;
      return true;
    } on ApiException catch (error) {
      _error = error.message;
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> requestPasswordReset(String email) async {
    _setBusy(true);
    try {
      await _repository.forgotPassword(email.trim());
      _error = null;
    } on ApiException catch (error) {
      _error = error.message;
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) async {
    _setBusy(true);
    try {
      await _repository.resetPassword(
        email: email.trim(),
        token: token.trim(),
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      _error = null;
    } on ApiException catch (error) {
      _error = error.message;
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) => _repository.changePassword(
    currentPassword: currentPassword,
    password: password,
    passwordConfirmation: passwordConfirmation,
  );

  Future<void> signOut() async {
    _setBusy(true);
    try {
      await _repository.logout();
    } catch (_) {
      await _tokens.clear();
    } finally {
      _user = null;
      _status = AuthStatus.signedOut;
      _error = null;
      _canRetrySession = false;
      _setBusy(false);
    }
  }

  Future<void> expireSession() async {
    await _tokens.clear();
    _user = null;
    _status = AuthStatus.signedOut;
    _error = 'Your session has expired. Please sign in again.';
    _canRetrySession = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }
}
