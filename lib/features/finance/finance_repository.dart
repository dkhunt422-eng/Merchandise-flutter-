import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'finance_models.dart';

class FinanceRepository {
  FinanceRepository(this._api);

  final ApiClient _api;

  Future<FinanceSummary> summary() async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/finance/summary',
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'The server returned an invalid finance summary.',
        );
      }
      return FinanceSummary.fromJson(data);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<ExpensePage> expenses({String query = '', int page = 1}) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/expenses',
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          'page': page,
          'per_page': 20,
        },
      );
      final body = response.data ?? const <String, dynamic>{};
      final rows = body['data'] as List<dynamic>? ?? const [];
      final meta = body['meta'] as Map<String, dynamic>? ?? const {};
      return ExpensePage(
        records: rows
            .map((row) => ExpenseRecord.fromJson(row as Map<String, dynamic>))
            .toList(growable: false),
        currentPage: meta['current_page'] as int? ?? 1,
        lastPage: meta['last_page'] as int? ?? 1,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<FinanceTransactionPage> transactions({
    String query = '',
    String? direction,
    String? from,
    String? to,
    int page = 1,
  }) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/finance/transactions',
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          'direction': ?direction,
          'from': ?from,
          'to': ?to,
          'page': page,
          'per_page': 20,
        },
      );
      final body = response.data ?? const <String, dynamic>{};
      return FinanceTransactionPage.fromJson(body);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<ExpenseRecord> save(Map<String, dynamic> payload, {int? id}) async {
    try {
      final response = id == null
          ? await _api.dio.post<Map<String, dynamic>>(
              '/expenses',
              data: payload,
            )
          : await _api.dio.put<Map<String, dynamic>>(
              '/expenses/$id',
              data: payload,
            );
      final row = response.data?['data'];
      if (row is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'The server returned an invalid expense response.',
        );
      }
      return ExpenseRecord.fromJson(row);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> archive(int id) async {
    try {
      await _api.dio.delete<void>('/expenses/$id');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }
}
