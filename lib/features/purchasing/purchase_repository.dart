import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'purchase_models.dart';

class PurchaseRepository {
  PurchaseRepository(this._api);

  final ApiClient _api;

  Future<PurchasePage> list({
    String query = '',
    String? status,
    String? orderStatus,
    int page = 1,
  }) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/purchases',
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          if (status != null && status != 'all') 'status': status,
          if (orderStatus != null && orderStatus != 'all')
            'order_status': orderStatus,
          'page': page,
          'per_page': 20,
        },
      );
      final body = response.data ?? const <String, dynamic>{};
      final rows = body['data'] as List<dynamic>? ?? const [];
      final meta = body['meta'] as Map<String, dynamic>? ?? const {};
      return PurchasePage(
        purchases: rows
            .map(
              (row) =>
                  PurchaseOrderRecord.fromJson(row as Map<String, dynamic>),
            )
            .toList(growable: false),
        currentPage: meta['current_page'] as int? ?? 1,
        lastPage: meta['last_page'] as int? ?? 1,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PurchaseOrderRecord> get(int id) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/purchases/$id',
      );
      return PurchaseOrderRecord.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PurchaseOrderRecord> save(
    Map<String, dynamic> payload, {
    int? id,
  }) async {
    try {
      final response = id == null
          ? await _api.dio.post<Map<String, dynamic>>(
              '/purchases',
              data: payload,
            )
          : await _api.dio.put<Map<String, dynamic>>(
              '/purchases/$id',
              data: payload,
            );
      return PurchaseOrderRecord.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PurchaseOrderRecord> pay(
    int id, {
    required String amount,
    required String method,
    String? reference,
  }) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/purchases/$id/payments',
        data: {
          'amount': amount,
          'payment_method': method,
          if (reference != null && reference.trim().isNotEmpty)
            'reference': reference.trim(),
        },
      );
      return PurchaseOrderRecord.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PurchaseOrderRecord> placeOrder(int id) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/purchases/$id/order',
      );
      return PurchaseOrderRecord.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PurchaseOrderRecord> receive(int id) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/purchases/$id/receive',
      );
      return PurchaseOrderRecord.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PurchaseOrderRecord> voidPurchase(int id) async {
    try {
      final response = await _api.dio.delete<Map<String, dynamic>>(
        '/purchases/$id',
      );
      return PurchaseOrderRecord.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  static Map<String, dynamic> _single(Map<String, dynamic>? body) {
    final row = body?['data'];
    if (row is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'The server returned an invalid purchase response.',
      );
    }
    return row;
  }
}
