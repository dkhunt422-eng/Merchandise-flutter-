import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'audit_log_models.dart';

class AuditLogRepository {
  AuditLogRepository(this._api);

  final ApiClient _api;

  Future<AuditLogPage> list({
    String query = '',
    String? from,
    String? to,
    int page = 1,
  }) async {
    try {
      final queryParameters = <String, dynamic>{'page': page, 'per_page': 25};
      if (query.trim().isNotEmpty) queryParameters['q'] = query.trim();
      if (from != null) queryParameters['from'] = from;
      if (to != null) queryParameters['to'] = to;
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/audit-logs',
        queryParameters: queryParameters,
      );
      final body = response.data;
      if (body == null || body['data'] is! List) {
        throw const ApiException(
          message: 'The server returned an invalid audit log response.',
        );
      }
      return AuditLogPage.fromJson(body);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }
}
