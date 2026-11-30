import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'inventory_item.dart';

class InventoryRepository {
  InventoryRepository(this._api);

  final ApiClient _api;

  Future<InventoryPage> list({
    String query = '',
    int page = 1,
    int perPage = 25,
  }) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/inventory',
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          'page': page,
          'per_page': perPage.clamp(1, 100),
        },
      );
      final body = response.data ?? const <String, dynamic>{};
      final rows = body['data'] as List<dynamic>? ?? const [];
      final meta = body['meta'] as Map<String, dynamic>? ?? const {};
      return InventoryPage(
        items: rows
            .map((row) => InventoryItem.fromJson(row as Map<String, dynamic>))
            .toList(),
        currentPage: meta['current_page'] as int? ?? 1,
        lastPage: meta['last_page'] as int? ?? 1,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<List<InventoryCategory>> categories() async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/inventory/categories',
      );
      final rows = response.data?['data'] as List<dynamic>? ?? const [];
      return rows
          .map((row) => InventoryCategory.fromJson(row as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<InventoryCategory> createCategory(String name) => _writeCategory(
    () => _api.dio.post<Map<String, dynamic>>(
      '/inventory/categories',
      data: {'name': name.trim()},
    ),
  );

  Future<InventoryCategory> updateCategory(int id, String name) =>
      _writeCategory(
        () => _api.dio.put<Map<String, dynamic>>(
          '/inventory/categories/$id',
          data: {'name': name.trim()},
        ),
      );

  Future<void> deleteCategory(int id) async {
    try {
      await _api.dio.delete<void>('/inventory/categories/$id');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<InventoryCategory> _writeCategory(
    Future<Response<Map<String, dynamic>>> Function() request,
  ) async {
    try {
      final response = await request();
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'The server returned an invalid category response.',
        );
      }
      return InventoryCategory.fromJson(data);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<InventoryMovementPage> transactions(int itemId, {int page = 1}) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/inventory/$itemId/transactions',
        queryParameters: {'page': page, 'per_page': 25},
      );
      final body = response.data ?? const <String, dynamic>{};
      final rows = body['data'] as List<dynamic>? ?? const [];
      final meta = body['meta'] as Map<String, dynamic>? ?? const {};
      return InventoryMovementPage(
        movements: rows
            .map(
              (row) => InventoryMovement.fromJson(row as Map<String, dynamic>),
            )
            .toList(),
        currentPage: meta['current_page'] as int? ?? 1,
        lastPage: meta['last_page'] as int? ?? 1,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<InventoryItem> create(Map<String, dynamic> payload) => _writeItem(
    () => _api.dio.post<Map<String, dynamic>>('/inventory', data: payload),
  );

  Future<InventoryItem> update(int id, Map<String, dynamic> payload) =>
      _writeItem(
        () =>
            _api.dio.put<Map<String, dynamic>>('/inventory/$id', data: payload),
      );

  Future<InventoryItem> adjust(
    int id, {
    required String quantityDelta,
    required String netWeightDeltaG,
    required String notes,
  }) => _writeItem(
    () => _api.dio.post<Map<String, dynamic>>(
      '/inventory/$id/adjustments',
      data: {
        'quantity_delta': quantityDelta,
        'net_weight_delta_g': netWeightDeltaG,
        'notes': notes,
      },
    ),
  );

  Future<void> delete(int id) async {
    try {
      await _api.dio.delete<void>('/inventory/$id');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<InventoryItem> _writeItem(
    Future<Response<Map<String, dynamic>>> Function() request,
  ) async {
    try {
      final response = await request();
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'The server returned an invalid inventory response.',
        );
      }
      return InventoryItem.fromJson(data);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }
}
