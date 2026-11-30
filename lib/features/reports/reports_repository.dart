import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'report_models.dart';

class ReportsRepository {
  ReportsRepository(this._api);

  final ApiClient _api;

  Future<BusinessReport> getReport({
    required String type,
    required String from,
    required String to,
    int page = 1,
  }) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/reports/$type',
        queryParameters: {'from': from, 'to': to, 'page': page, 'per_page': 20},
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'The server returned an invalid report response.',
        );
      }
      return BusinessReport.fromJson(data);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<List<Map<String, dynamic>>> getAllRows({
    required String type,
    required String from,
    required String to,
  }) async {
    final rows = <Map<String, dynamic>>[];
    var page = 1;
    var lastPage = 1;
    do {
      final report = await getReport(
        type: type,
        from: from,
        to: to,
        page: page,
      );
      rows.addAll(report.rows);
      if (rows.length > 10000) {
        throw const ApiException(
          message: 'This export exceeds 10,000 rows. Narrow the date range.',
        );
      }
      lastPage = report.lastPage;
      page++;
    } while (page <= lastPage);

    return rows;
  }
}
