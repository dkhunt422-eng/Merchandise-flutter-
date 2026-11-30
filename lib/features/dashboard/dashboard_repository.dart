import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import 'dashboard_summary.dart';

class DashboardRepository {
  DashboardRepository(this._api);

  final ApiClient _api;

  Future<DashboardSummary> summary() async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>('/dashboard');
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Invalid dashboard response');
      }
      return DashboardSummary.fromJson(data);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }
}
