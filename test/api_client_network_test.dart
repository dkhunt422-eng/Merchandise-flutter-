import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchandise/core/network/api_client.dart';

void main() {
  test('default emulator timeout gives the ADB reverse launcher command', () {
    final error = DioException(
      requestOptions: RequestOptions(
        baseUrl: 'http://10.0.2.2:8000/api/v1',
        path: '/login',
      ),
      type: DioExceptionType.connectionTimeout,
    );

    final message = ApiClient.exceptionFrom(error).message;

    expect(message, contains('10.0.2.2 is emulator-only'));
    expect(message, contains('.\\run-android-emulator.ps1 -Port 8000'));
    expect(message, contains('API_BASE_URL=http://127.0.0.1:8000/api/v1'));
    expect(message, contains('Health check on the computer:'));
    expect(message, contains('http://127.0.0.1:8000/api/v1/health'));
  });

  test('emulator timeout uses the configured API port', () {
    final error = DioException(
      requestOptions: RequestOptions(
        baseUrl: 'http://10.0.2.2:8123/api/v1',
        path: '/login',
      ),
      type: DioExceptionType.connectionTimeout,
    );

    final message = ApiClient.exceptionFrom(error).message;

    expect(message, contains('.\\run-android-emulator.ps1 -Port 8123'));
    expect(message, contains('API_BASE_URL=http://127.0.0.1:8123/api/v1'));
    expect(message, contains('http://127.0.0.1:8123/api/v1/health'));
    expect(message, isNot(contains('tcp:8000')));
  });
}
