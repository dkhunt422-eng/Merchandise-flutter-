import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'settings_models.dart';

class SettingsRepository {
  SettingsRepository(this._api);

  final ApiClient _api;

  Future<BusinessProfile> businessProfile() async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/settings/business-profile',
      );
      return BusinessProfile.fromJson(_data(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<BusinessProfile> updateBusinessProfile(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _api.dio.put<Map<String, dynamic>>(
        '/settings/business-profile',
        data: payload,
      );
      return BusinessProfile.fromJson(_data(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<UserPreferences> preferences() async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/settings/preferences',
      );
      return UserPreferences.fromJson(_data(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<UserPreferences> updatePreferences({
    required String themeMode,
    required bool compactMode,
  }) async {
    try {
      final response = await _api.dio.put<Map<String, dynamic>>(
        '/settings/preferences',
        data: {'theme_mode': themeMode, 'compact_mode': compactMode},
      );
      return UserPreferences.fromJson(_data(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  static Map<String, dynamic> _data(Map<String, dynamic>? response) {
    final data = response?['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'The server returned an invalid settings response.',
      );
    }
    return data;
  }
}
