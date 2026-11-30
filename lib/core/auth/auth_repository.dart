import 'package:dio/dio.dart';

import '../network/api_client.dart';
import '../network/api_exception.dart';
import 'auth_user.dart';
import 'token_store.dart';

class AuthSession {
  const AuthSession({required this.user, required this.token});

  final AuthUser user;
  final String token;
}

class AuthRepository {
  AuthRepository(this._api, this._tokens);

  final ApiClient _api;
  final TokenStore _tokens;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/login',
        data: {
          'email': email,
          'password': password,
          'device_name': 'Raj Silver Flutter app',
        },
      );
      final data = response.data?['data'] as Map<String, dynamic>?;
      if (data == null ||
          data['token'] is! String ||
          data['user'] is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'The server returned an invalid sign-in response.',
        );
      }
      final token = data['token'] as String;
      await _tokens.write(token);
      return AuthSession(
        user: AuthUser.fromJson(data['user'] as Map<String, dynamic>),
        token: token,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<AuthUser> currentUser() async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>('/me');
      final body = response.data?['data'];
      if (body is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'The server returned an invalid account response.',
        );
      }
      return AuthUser.fromJson(body);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> logout() async {
    try {
      await _api.dio.post<void>('/logout');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    } finally {
      await _tokens.clear();
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _api.dio.post<void>('/forgot-password', data: {'email': email});
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      await _api.dio.post<void>(
        '/reset-password',
        data: {
          'email': email,
          'token': token,
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      await _api.dio.post<void>(
        '/change-password',
        data: {
          'current_password': currentPassword,
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }
}
