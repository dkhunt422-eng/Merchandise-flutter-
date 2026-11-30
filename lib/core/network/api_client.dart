import 'package:dio/dio.dart';

import '../auth/token_store.dart';
import '../config/api_config.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient(this._tokens)
    : dio = Dio(
        BaseOptions(
          baseUrl: ApiConfig.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 20),
          sendTimeout: const Duration(seconds: 20),
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
          headers: const {'Accept': 'application/json'},
        ),
      ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokens.read();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401 &&
              error.requestOptions.headers['Authorization'] != null) {
            await onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final TokenStore _tokens;
  final Dio dio;

  Future<void> Function()? onUnauthorized;

  static ApiException exceptionFrom(DioException error) {
    final response = error.response;
    final body = response?.data;
    final fieldErrors = <String, List<String>>{};
    String? message;

    if (body is Map<String, dynamic>) {
      message = body['message'] as String?;
      final rawErrors = body['errors'];
      if (rawErrors is Map) {
        for (final entry in rawErrors.entries) {
          final value = entry.value;
          if (value is List) {
            fieldErrors[entry.key.toString()] = value
                .map((item) => item.toString())
                .toList();
          }
        }
      }
    }

    return ApiException(
      message: message ?? _networkMessage(error),
      statusCode: response?.statusCode,
      fieldErrors: fieldErrors,
    );
  }

  static String _networkMessage(DioException error) {
    final target = error.requestOptions.uri;
    final address = '${target.scheme}://${target.authority}';
    final healthUrl =
        '${ApiConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '')}/health';
    return switch (error.type) {
      DioExceptionType.connectionTimeout => _connectionMessage(
        address,
        healthUrl,
        port: target.port,
        timedOut: true,
      ),
      DioExceptionType.sendTimeout || DioExceptionType.receiveTimeout =>
        'The API at $address did not finish the request in time. Check that Laravel and its database are running.',
      DioExceptionType.connectionError => _connectionMessage(
        address,
        healthUrl,
        port: target.port,
      ),
      _ => 'The request to $address could not be completed. Please try again.',
    };
  }

  static String _connectionMessage(
    String address,
    String healthUrl, {
    required int port,
    bool timedOut = false,
  }) {
    final issue = timedOut
        ? 'Connection to $address timed out.'
        : 'Could not connect to $address.';
    final localApiUrl = Uri.parse(
      ApiConfig.baseUrl,
    ).replace(scheme: 'http', host: '127.0.0.1', port: port).toString();
    final isLocalAndroidRoute =
        address.contains('10.0.2.2') ||
        address.contains('127.0.0.1') ||
        address.contains('localhost');
    final routeHint = isLocalAndroidRoute
        ? 'The local API is not running or Android port forwarding is inactive. From the repository root run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\\run-android-usb.ps1 -Port $port -DeviceId <emulator-5554-or-phone-serial>`. The helper starts local services when needed, applies ADB reverse, and launches Flutter with `API_BASE_URL=$localApiUrl`.'
        : 'Check that Laravel is running and that this device can reach the configured host.';
    final diagnosticHealthUrl = isLocalAndroidRoute
        ? '${localApiUrl.replaceFirst(RegExp(r'/+$'), '')}/health'
        : healthUrl;
    final healthLabel = isLocalAndroidRoute
        ? 'Health check on the development computer'
        : 'Health check';

    return '$issue $routeHint $healthLabel: $diagnosticHealthUrl';
  }
}
