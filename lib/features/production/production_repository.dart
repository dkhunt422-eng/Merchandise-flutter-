import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import 'production_models.dart';

class ProductionRepository {
  ProductionRepository(this._api);

  final ApiClient _api;

  Future<List<ProductionJob>> list({String query = '', String? status}) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/production/jobs',
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          ...?_optionalField('status', status),
          'per_page': 100,
        },
      );
      return _rows(response.data).map(ProductionJob.fromJson).toList();
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<ProductionJob> get(int id) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/production/jobs/$id',
      );
      return ProductionJob.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<ProductionJob> save(Map<String, dynamic> payload, {int? id}) async {
    try {
      final response = id == null
          ? await _api.dio.post<Map<String, dynamic>>(
              '/production/jobs',
              data: payload,
            )
          : await _api.dio.put<Map<String, dynamic>>(
              '/production/jobs/$id',
              data: payload,
            );
      return ProductionJob.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> archive(int id) async {
    try {
      await _api.dio.delete<void>('/production/jobs/$id');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<ProductionJob> allocate(
    int jobId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/production/jobs/$jobId/materials',
        data: payload,
      );
      return ProductionJob.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<ProductionJob> recordUse(
    int jobId,
    int lineId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/production/jobs/$jobId/materials/$lineId/consumption',
        data: payload,
      );
      return ProductionJob.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<ProductionJob> setStatus(
    int jobId,
    String status, {
    String? notes,
  }) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/production/jobs/$jobId/status',
        data: {'status': status, ...?_optionalField('notes', notes)},
      );
      return ProductionJob.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<ProductionJob> setStage(
    int jobId,
    int stageId,
    String status, {
    String? notes,
  }) async {
    try {
      final response = await _api.dio.put<Map<String, dynamic>>(
        '/production/jobs/$jobId/stages/$stageId',
        data: {'status': status, ...?_optionalField('notes', notes)},
      );
      return ProductionJob.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<ProductionJob> complete(
    int jobId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/production/jobs/$jobId/complete',
        data: payload,
      );
      return ProductionJob.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  static List<Map<String, dynamic>> _rows(Map<String, dynamic>? body) {
    final rows = body?['data'];
    if (rows is! List) {
      throw const FormatException('Invalid production list response.');
    }
    return rows.map((row) => row as Map<String, dynamic>).toList();
  }

  static Map<String, dynamic> _single(Map<String, dynamic>? body) {
    final row = body?['data'];
    if (row is! Map<String, dynamic>) {
      throw const FormatException('Invalid production response.');
    }
    return row;
  }
}

Map<String, dynamic>? _optionalField(String key, String? value) =>
    value == null ? null : {key: value};
