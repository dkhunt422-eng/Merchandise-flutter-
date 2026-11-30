import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import 'access_models.dart';

class AccessRepository {
  AccessRepository(this._api);

  final ApiClient _api;

  Future<AccessUserPage> users({String query = '', int page = 1}) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/users',
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          'page': page,
          'per_page': 25,
        },
      );
      final body = response.data ?? const <String, dynamic>{};
      final rows = body['data'] as List<dynamic>? ?? const [];
      final meta = body['meta'] as Map<String, dynamic>? ?? const {};
      return AccessUserPage(
        users: rows
            .map((row) => ManagedUser.fromJson(row as Map<String, dynamic>))
            .toList(growable: false),
        currentPage: meta['current_page'] as int? ?? 1,
        lastPage: meta['last_page'] as int? ?? 1,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<List<AccessRole>> roles() async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>('/roles');
      final rows = response.data?['data'] as List<dynamic>? ?? const [];
      return rows
          .map((row) => AccessRole.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<List<AccessPermission>> permissions() async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>('/permissions');
      final rows = response.data?['data'] as List<dynamic>? ?? const [];
      return rows
          .map((row) => AccessPermission.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<ManagedUser> saveUser({
    int? id,
    required Map<String, dynamic> data,
  }) async {
    try {
      final response = id == null
          ? await _api.dio.post<Map<String, dynamic>>('/users', data: data)
          : await _api.dio.put<Map<String, dynamic>>('/users/$id', data: data);
      return ManagedUser.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> archiveUser(int id) async {
    try {
      await _api.dio.delete<void>('/users/$id');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> saveRole({int? id, required Map<String, dynamic> data}) async {
    try {
      if (id == null) {
        await _api.dio.post<void>('/roles', data: data);
      } else {
        await _api.dio.put<void>('/roles/$id', data: data);
      }
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> deleteRole(int id) async {
    try {
      await _api.dio.delete<void>('/roles/$id');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }
}
