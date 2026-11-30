import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'party.dart';

class PartyRepository {
  PartyRepository(this._api);

  final ApiClient _api;

  String _path(PartyKind kind) =>
      kind == PartyKind.customer ? '/customers' : '/suppliers';

  Future<PartyPage> list(
    PartyKind kind, {
    String query = '',
    int page = 1,
    int perPage = 25,
  }) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        _path(kind),
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          'page': page,
          'per_page': perPage.clamp(1, 100),
        },
      );
      final body = response.data ?? const <String, dynamic>{};
      final rows = body['data'] as List<dynamic>? ?? const [];
      final meta = body['meta'] as Map<String, dynamic>? ?? const {};
      return PartyPage(
        records: rows
            .map((row) => PartyRecord.fromJson(row as Map<String, dynamic>))
            .toList(),
        currentPage: meta['current_page'] as int? ?? 1,
        lastPage: meta['last_page'] as int? ?? 1,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PartyAccount> account(PartyKind kind, int id) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '${_path(kind)}/$id/account',
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'The server returned an invalid account summary.',
        );
      }
      return PartyAccount.fromJson(data);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PartyHistoryPage> history(
    PartyKind kind,
    int id, {
    required String type,
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '${_path(kind)}/$id/history',
        queryParameters: {
          'type': type,
          'page': page,
          'per_page': perPage.clamp(1, 100),
        },
      );
      final body = response.data;
      if (body == null || body['data'] is! List) {
        throw const ApiException(
          message: 'The server returned invalid account history.',
        );
      }
      return PartyHistoryPage.fromJson(body);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PartyRecord> create(PartyKind kind, Map<String, dynamic> data) =>
      _write(
        () => _api.dio.post<Map<String, dynamic>>(_path(kind), data: data),
      );

  Future<PartyRecord> update(
    PartyKind kind,
    int id,
    Map<String, dynamic> data,
  ) => _write(
    () => _api.dio.put<Map<String, dynamic>>('${_path(kind)}/$id', data: data),
  );

  Future<void> delete(PartyKind kind, int id) async {
    try {
      await _api.dio.delete<void>('${_path(kind)}/$id');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<PartyRecord> _write(
    Future<Response<Map<String, dynamic>>> Function() request,
  ) async {
    try {
      final response = await request();
      final row = response.data?['data'];
      if (row is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'The server returned an invalid directory response.',
        );
      }
      return PartyRecord.fromJson(row);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }
}
