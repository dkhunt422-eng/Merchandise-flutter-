import 'package:flutter_test/flutter_test.dart';
import 'package:merchandise/core/auth/token_store.dart';
import 'package:merchandise/core/network/api_client.dart';

void main() {
  const runIntegration = bool.fromEnvironment('RUN_API_INTEGRATION');

  test(
    'Dio reaches the configured Laravel API and reads database health',
    () async {
      final response = await ApiClient(_EmptyTokenStore())
          .dio
          .get<Object?>('/health');
      final payload = response.data! as Map<String, dynamic>;
      final data = payload['data']! as Map<String, dynamic>;

      expect(response.statusCode, 200);
      expect(data['status'], 'ok');
      expect(data['database'], 'ok');
    },
    skip: runIntegration
        ? false
        : 'Set RUN_API_INTEGRATION=true and API_BASE_URL to run against Laravel.',
  );
}

class _EmptyTokenStore extends TokenStore {
  @override
  Future<String?> read() async => null;
}
