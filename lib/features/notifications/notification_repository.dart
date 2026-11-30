import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import 'notification_models.dart';

class NotificationRepository {
  NotificationRepository(this._api);

  final ApiClient _api;

  Future<NotificationPage> list({String status = 'all', int page = 1}) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/notifications',
        queryParameters: {'status': status, 'page': page, 'per_page': 30},
      );
      final body = response.data ?? const <String, dynamic>{};
      final rows = body['data'] as List<dynamic>? ?? const [];
      final meta = body['meta'] as Map<String, dynamic>? ?? const {};
      return NotificationPage(
        records: rows
            .map(
              (row) => NotificationRecord.fromJson(row as Map<String, dynamic>),
            )
            .toList(growable: false),
        currentPage: meta['current_page'] as int? ?? 1,
        lastPage: meta['last_page'] as int? ?? 1,
      );
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> markRead(int id) async {
    try {
      await _api.dio.post<void>('/notifications/$id/read');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _api.dio.post<void>('/notifications/read-all');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> dismiss(int id) async {
    try {
      await _api.dio.delete<void>('/notifications/$id');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> clearRead() async {
    try {
      await _api.dio.delete<void>('/notifications/read');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }
}
