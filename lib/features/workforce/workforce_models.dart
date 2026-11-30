class EmployeeRecord {
  const EmployeeRecord({
    required this.id,
    required this.employeeCode,
    required this.name,
    required this.employmentStatus,
    this.userId,
    this.email,
    this.phone,
    this.jobTitle,
    this.department,
    this.dateOfJoining,
    this.salaryAmount,
    this.salaryFrequency,
  });

  final int id;
  final String employeeCode;
  final String name;
  final String employmentStatus;
  final int? userId;
  final String? email;
  final String? phone;
  final String? jobTitle;
  final String? department;
  final String? dateOfJoining;
  final String? salaryAmount;
  final String? salaryFrequency;

  factory EmployeeRecord.fromJson(Map<String, dynamic> json) => EmployeeRecord(
    id: json['id'] as int,
    employeeCode: json['employee_code'] as String? ?? '',
    name: json['name'] as String? ?? '',
    employmentStatus: json['employment_status'] as String? ?? 'active',
    userId: json['user_id'] as int?,
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    jobTitle: json['job_title'] as String?,
    department: json['department'] as String?,
    dateOfJoining: json['date_of_joining'] as String?,
    salaryAmount: json['salary_amount'] as String?,
    salaryFrequency: json['salary_frequency'] as String?,
  );
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.employeeCode,
    required this.date,
    required this.status,
    this.checkInAt,
    this.checkOutAt,
    this.notes,
  });

  final int id;
  final int employeeId;
  final String employeeName;
  final String employeeCode;
  final String date;
  final String status;
  final String? checkInAt;
  final String? checkOutAt;
  final String? notes;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) =>
      AttendanceRecord(
        id: json['id'] as int,
        employeeId: json['employee_id'] as int,
        employeeName: json['employee_name'] as String? ?? '',
        employeeCode: json['employee_code'] as String? ?? '',
        date: json['attendance_date'] as String? ?? '',
        status: json['status'] as String? ?? 'absent',
        checkInAt: json['check_in_at'] as String?,
        checkOutAt: json['check_out_at'] as String?,
        notes: json['notes'] as String?,
      );
}

class LeaveRecord {
  const LeaveRecord({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.employeeCode,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.status,
    this.jobTitle,
    this.reviewerNotes,
  });

  final int id;
  final int employeeId;
  final String employeeName;
  final String employeeCode;
  final String leaveType;
  final String startDate;
  final String endDate;
  final String reason;
  final String status;
  final String? jobTitle;
  final String? reviewerNotes;

  factory LeaveRecord.fromJson(Map<String, dynamic> json) => LeaveRecord(
    id: json['id'] as int,
    employeeId: json['employee_id'] as int,
    employeeName: json['employee_name'] as String? ?? '',
    employeeCode: json['employee_code'] as String? ?? '',
    leaveType: json['leave_type'] as String? ?? 'other',
    startDate: json['start_date'] as String? ?? '',
    endDate: json['end_date'] as String? ?? '',
    reason: json['reason'] as String? ?? '',
    status: json['status'] as String? ?? 'pending',
    jobTitle: json['job_title'] as String?,
    reviewerNotes: json['reviewer_notes'] as String?,
  );
}
