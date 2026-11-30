import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../parties/party.dart';
import 'billing_models.dart';

class BillingRepository {
  BillingRepository(this._api);

  final ApiClient _api;

  Future<BillPage> list({
    String query = '',
    String? status,
    int page = 1,
  }) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/bills',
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
      return BillPage(
        bills: rows
            .map((row) => SalesBill.fromJson(row as Map<String, dynamic>))
            .toList(growable: false),
        currentPage: meta['current_page'] as int? ?? 1,
        lastPage: meta['last_page'] as int? ?? 1,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<SalesBill> get(int id) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>('/bills/$id');
      return SalesBill.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PartyPage> customers(String query) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/customers',
        queryParameters: {'q': query.trim(), 'per_page': 20},
      );
      final body = response.data ?? const <String, dynamic>{};
      final rows = body['data'] as List<dynamic>? ?? const [];
      final meta = body['meta'] as Map<String, dynamic>? ?? const {};
      return PartyPage(
        records: rows
            .map((row) => PartyRecord.fromJson(row as Map<String, dynamic>))
            .toList(growable: false),
        currentPage: meta['current_page'] as int? ?? 1,
        lastPage: meta['last_page'] as int? ?? 1,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<SalesBill> save(Map<String, dynamic> payload, {int? id}) async {
    try {
      final response = id == null
          ? await _api.dio.post<Map<String, dynamic>>('/bills', data: payload)
          : await _api.dio.put<Map<String, dynamic>>(
              '/bills/$id',
              data: payload,
            );
      return SalesBill.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<SalesBill> pay(
    int id, {
    required String amount,
    required String method,
    String? reference,
    String? notes,
  }) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/bills/$id/payments',
        data: {
          'amount': amount,
          'payment_method': method,
          if (reference != null && reference.trim().isNotEmpty)
            'reference': reference.trim(),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      return SalesBill.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<SalesBill> voidBill(int id) async {
    try {
      final response = await _api.dio.delete<Map<String, dynamic>>(
        '/bills/$id',
      );
      return SalesBill.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  static Map<String, dynamic> _single(Map<String, dynamic>? body) {
    final row = body?['data'];
    if (row is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'The server returned an invalid bill response.',
      );
    }
    return row;
  }
}
