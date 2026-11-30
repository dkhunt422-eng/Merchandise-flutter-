import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'sales_order_models.dart';

class SalesOrderRepository {
  SalesOrderRepository(this._api);

  final ApiClient _api;

  Future<SalesOrderPage> list({
    String query = '',
    String? status,
    int page = 1,
  }) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/sales-orders',
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          if (status != null && status != 'all') 'status': status,
          'page': page,
          'per_page': 20,
        },
      );
      final body = response.data ?? const <String, dynamic>{};
      final rows = body['data'] as List<dynamic>? ?? const [];
      final meta = body['meta'] as Map<String, dynamic>? ?? const {};
      return SalesOrderPage(
        orders: rows
            .map((row) => SalesOrder.fromJson(row as Map<String, dynamic>))
            .toList(growable: false),
        currentPage: meta['current_page'] as int? ?? 1,
        lastPage: meta['last_page'] as int? ?? 1,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<SalesOrder> save(Map<String, dynamic> payload, {int? id}) async {
    try {
      final response = id == null
          ? await _api.dio.post<Map<String, dynamic>>(
              '/sales-orders',
              data: payload,
            )
          : await _api.dio.put<Map<String, dynamic>>(
              '/sales-orders/$id',
              data: payload,
            );
      return SalesOrder.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<SalesOrder> confirm(int id) => _action(id, 'confirm');

  Future<SalesOrder> cancel(int id) => _action(id, 'cancel');

  Future<SalesOrder> deleteDraft(int id) async {
    try {
      final response = await _api.dio.delete<Map<String, dynamic>>(
        '/sales-orders/$id',
      );
      return SalesOrder.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<SalesOrder> invoice(
    int id, {
    required String billNumber,
    required String billedAt,
    String? dueDate,
  }) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/sales-orders/$id/invoice',
        data: {
          'bill_number': billNumber,
          'billed_at': billedAt,
          if (dueDate != null && dueDate.isNotEmpty) 'due_date': dueDate,
        },
      );
      return SalesOrder.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<SalesOrder> _action(int id, String action) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/sales-orders/$id/$action',
      );
      return SalesOrder.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  static Map<String, dynamic> _single(Map<String, dynamic>? body) {
    final row = body?['data'];
    if (row is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'The server returned an invalid sales order response.',
      );
    }
    return row;
  }
}
