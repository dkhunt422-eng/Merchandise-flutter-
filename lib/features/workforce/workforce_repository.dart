import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import 'workforce_models.dart';

class WorkforceRepository {
  WorkforceRepository(this._api);

  final ApiClient _api;

  Future<List<EmployeeRecord>> employees({String query = ''}) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/employees',
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          'per_page': 100,
        },
      );
      return _rows(response.data).map(EmployeeRecord.fromJson).toList();
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<AttendancePage> attendance({required String date}) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/attendance',
        queryParameters: {'date': date, 'per_page': 100},
      );
      final rows = _rows(response.data).map(AttendanceRecord.fromJson).toList();
      return AttendancePage(rows);
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<AttendanceRecord> markAttendance({
    required int employeeId,
    required String date,
    required String status,
    String? checkInAt,
    String? checkOutAt,
    String? notes,
  }) async {
    try {
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/attendance',
        data: {
          'employee_id': employeeId,
          'attendance_date': date,
          'status': status,
          ...?_optionalField('check_in_at', checkInAt),
          ...?_optionalField('check_out_at', checkOutAt),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      return AttendanceRecord.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<EmployeeRecord> saveEmployee(
    Map<String, dynamic> payload, {
    int? id,
  }) async {
    try {
      final response = id == null
          ? await _api.dio.post<Map<String, dynamic>>(
              '/employees',
              data: payload,
            )
          : await _api.dio.put<Map<String, dynamic>>(
              '/employees/$id',
              data: payload,
            );
      return EmployeeRecord.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<void> archiveEmployee(int id) async {
    try {
      await _api.dio.delete<void>('/employees/$id');
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<List<LeaveRecord>> leaves({String? status}) async {
    try {
      final response = await _api.dio.get<Map<String, dynamic>>(
        '/leaves',
        queryParameters: {
          ...?_optionalField('status', status),
          'per_page': 100,
        },
      );
      return _rows(response.data).map(LeaveRecord.fromJson).toList();
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<LeaveRecord> saveLeave(Map<String, dynamic> payload, {int? id}) async {
    try {
      final response = id == null
          ? await _api.dio.post<Map<String, dynamic>>('/leaves', data: payload)
          : await _api.dio.put<Map<String, dynamic>>(
              '/leaves/$id',
              data: payload,
            );
      return LeaveRecord.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  Future<LeaveRecord> reviewLeave(
    int id, {
    required bool approve,
    String? notes,
  }) async {
    try {
      final action = approve ? 'approve' : 'reject';
      final response = await _api.dio.post<Map<String, dynamic>>(
        '/leaves/$id/$action',
        data: {'reviewer_notes': notes},
      );
      return LeaveRecord.fromJson(_single(response.data));
    } on DioException catch (error) {
      throw ApiClient.exceptionFrom(error);
    }
  }

  static List<Map<String, dynamic>> _rows(Map<String, dynamic>? body) {
    final rows = body?['data'];
    if (rows is! List) {
      throw const FormatException('Invalid paginated API response.');
    }
    return rows.map((row) => row as Map<String, dynamic>).toList();
  }

  static Map<String, dynamic> _single(Map<String, dynamic>? body) {
    final row = body?['data'];
    if (row is! Map<String, dynamic>) {
      throw const FormatException('Invalid API response.');
    }
    return row;
  }
}

Map<String, String>? _optionalField(String key, String? value) =>
    value == null ? null : {key: value};

class AttendancePage {
  const AttendancePage(this.records);
  final List<AttendanceRecord> records;
}
