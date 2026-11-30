import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/auth/auth_user.dart';
import '../../core/network/api_exception.dart';
import 'workforce_models.dart';
import 'workforce_repository.dart';

Color get _workInk => appInk;
Color get _workMuted => appMuted;
Color get _workLine => appLine;
const _workGreen = Color(0xFF00B981);
const _workRed = Color(0xFFFF4050);
const _workOrange = Color(0xFFFF9800);

class EmployeeDirectoryScreen extends StatefulWidget {
  const EmployeeDirectoryScreen({super.key});

  @override
  State<EmployeeDirectoryScreen> createState() =>
      _EmployeeDirectoryScreenState();
}

class _EmployeeDirectoryScreenState extends State<EmployeeDirectoryScreen> {
  final _search = TextEditingController();
  List<EmployeeRecord> _employees = const [];
  List<AttendanceRecord> _attendance = const [];
  bool _loading = true;
  String? _error;
  bool _showAttendance = false;

  String get _today => _date(DateTime.now());

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthController>().user!;
    _showAttendance =
        !user.can('employees.view') && user.can('attendance.view');
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = context.read<AuthController>().user!;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = context.read<WorkforceRepository>();
      final results = await Future.wait([
        if (user.can('employees.view'))
          repository.employees(query: _search.text),
        if (user.can('attendance.view')) repository.attendance(date: _today),
      ]);
      var cursor = 0;
      if (user.can('employees.view')) {
        _employees = results[cursor++] as List<EmployeeRecord>;
      }
      if (user.can('attendance.view')) {
        _attendance = (results[cursor] as AttendancePage).records;
      }
      if (mounted) setState(() => _loading = false);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    final canViewEmployees = user.can('employees.view');
    final canViewAttendance = user.can('attendance.view');
    if (!canViewEmployees && !canViewAttendance) {
      return const Center(
        child: Text('You do not have permission to view workforce records.'),
      );
    }
    final attendanceByEmployee = {
      for (final row in _attendance) row.employeeId: row,
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Workforce',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _workInk,
                  ),
                ),
              ),
              if (user.can('leaves.view'))
                OutlinedButton.icon(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LeaveManagementScreen(),
                    ),
                  ),
                  icon: Icon(Icons.event_note_outlined, size: 18),
                  label: const Text('Leave'),
                ),
            ],
          ),
        ),
        if (canViewEmployees && canViewAttendance)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Directory')),
                ButtonSegment(value: true, label: Text('Attendance')),
              ],
              selected: {_showAttendance},
              onSelectionChanged: (selection) =>
                  setState(() => _showAttendance = selection.first),
            ),
          ),
        if (!_showAttendance &&
            canViewEmployees &&
            user.can('employees.create'))
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: TextButton.icon(
                onPressed: () => _editEmployee(),
                icon: Icon(Icons.add),
                label: const Text('Add employee'),
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (!_showAttendance && canViewEmployees) ...[
                  TextField(
                    controller: _search,
                    onChanged: (_) => _load(),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search employees',
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (_loading && _employees.isEmpty && _attendance.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  _errorCard(_error!, _load)
                else if (_showAttendance)
                  ..._attendanceContent(user, attendanceByEmployee)
                else if (_employees.isEmpty)
                  _emptyEmployees(user)
                else
                  ..._employees.map(
                    (employee) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _employeeCard(employee, user),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _attendanceContent(
    AuthUser user,
    Map<int, AttendanceRecord> byEmployee,
  ) {
    final counts = <String, int>{
      'present': _attendance.where((row) => row.status == 'present').length,
      'late': _attendance.where((row) => row.status == 'late').length,
      'absent': _attendance.where((row) => row.status == 'absent').length,
    };
    return [
      Row(
        children: [
          _stat('Present', '${counts['present']}', _workGreen),
          const SizedBox(width: 8),
          _stat('Late', '${counts['late']}', _workOrange),
          const SizedBox(width: 8),
          _stat('Absent', '${counts['absent']}', _workRed),
        ],
      ),
      const SizedBox(height: 18),
      Text(
        'Attendance · $_today',
        style: TextStyle(fontWeight: FontWeight.w700, color: _workInk),
      ),
      const SizedBox(height: 10),
      if (_employees.isEmpty && _attendance.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No employee records are available for attendance.',
            textAlign: TextAlign.center,
          ),
        )
      else if (_employees.isEmpty)
        for (final record in _attendance) _standaloneAttendanceCard(record)
      else
        for (final employee in _employees)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _attendanceCard(
              employee,
              byEmployee[employee.id],
              user.can('attendance.manage'),
            ),
          ),
    ];
  }

  Widget _standaloneAttendanceCard(AttendanceRecord record) => Card(
    color: Theme.of(context).colorScheme.surface,
    child: ListTile(
      title: Text(
        record.employeeName,
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text('${record.employeeCode} · ${record.date}'),
      trailing: Text(_titleCase(record.status)),
    ),
  );

  Widget _stat(String label, String value, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: _workLine),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 9,
              color: _workMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _employeeCard(EmployeeRecord employee, AuthUser user) {
    final canEdit = user.can('employees.update');
    final canArchive = user.can('employees.delete');
    final subtitle = [
      employee.jobTitle,
      employee.department,
    ].where((value) => value?.isNotEmpty == true).join(' · ');
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: _workLine),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE6E8EB),
          child: Text(
            employee.name.isEmpty ? '?' : employee.name[0].toUpperCase(),
          ),
        ),
        title: Text(
          employee.name,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${employee.employeeCode}${subtitle.isEmpty ? '' : ' · $subtitle'}${employee.phone == null ? '' : '\n${employee.phone}'}',
        ),
        isThreeLine: employee.phone != null,
        trailing: canEdit || canArchive
            ? PopupMenuButton<String>(
                onSelected: (value) => value == 'edit'
                    ? _editEmployee(employee)
                    : _archiveEmployee(employee),
                itemBuilder: (_) => [
                  if (canEdit)
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  if (canArchive)
                    const PopupMenuItem(
                      value: 'archive',
                      child: Text('Archive'),
                    ),
                ],
              )
            : null,
        onTap: () => _showEmployee(employee, user),
      ),
    );
  }

  Widget _attendanceCard(
    EmployeeRecord employee,
    AttendanceRecord? attendance,
    bool canManage,
  ) {
    final status = attendance?.status ?? 'not marked';
    final color = switch (status) {
      'present' => _workGreen,
      'late' => _workOrange,
      'absent' => _workRed,
      _ => _workMuted,
    };
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: _workLine),
      ),
      child: ListTile(
        title: Text(
          employee.name,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${employee.employeeCode}${attendance?.checkInAt == null ? '' : ' · In ${attendance!.checkInAt}'}',
        ),
        trailing: canManage
            ? PopupMenuButton<String>(
                tooltip: 'Set attendance status',
                onSelected: (value) => _mark(employee, value),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'present', child: Text('Present')),
                  PopupMenuItem(value: 'late', child: Text('Late')),
                  PopupMenuItem(value: 'absent', child: Text('Absent')),
                  PopupMenuItem(value: 'half_day', child: Text('Half day')),
                  PopupMenuItem(value: 'leave', child: Text('On leave')),
                ],
                child: Chip(
                  label: Text(
                    _titleCase(status),
                    style: TextStyle(color: color),
                  ),
                  backgroundColor: color.withValues(alpha: .1),
                ),
              )
            : Chip(
                label: Text(_titleCase(status), style: TextStyle(color: color)),
                backgroundColor: color.withValues(alpha: .1),
              ),
      ),
    );
  }

  Widget _emptyEmployees(AuthUser user) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 45, 20, 70),
    child: Column(
      children: [
        Icon(Icons.groups_outlined, size: 48, color: _workMuted),
        const SizedBox(height: 12),
        const Text(
          'No employees found',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        const SizedBox(height: 7),
        Text(
          'Employee records are loaded from the business API.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _workMuted),
        ),
        if (user.can('employees.create')) ...[
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _editEmployee(),
            icon: Icon(Icons.add),
            label: const Text('Add employee'),
          ),
        ],
      ],
    ),
  );

  Widget _errorCard(String error, VoidCallback retry) => Card(
    color: Theme.of(context).colorScheme.surface,
    child: ListTile(
      title: Text(error),
      trailing: IconButton(onPressed: retry, icon: Icon(Icons.refresh)),
    ),
  );

  Future<void> _mark(EmployeeRecord employee, String status) async {
    try {
      final clock = TimeOfDay.now();
      await context.read<WorkforceRepository>().markAttendance(
        employeeId: employee.id,
        date: _today,
        status: status,
        checkInAt: status == 'present' || status == 'late'
            ? '${clock.hour.toString().padLeft(2, '0')}:${clock.minute.toString().padLeft(2, '0')}'
            : null,
      );
      if (mounted) await _load();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _editEmployee([EmployeeRecord? employee]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EmployeeFormScreen(employee: employee)),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _archiveEmployee(EmployeeRecord employee) async {
    final repository = context.read<WorkforceRepository>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Archive ${employee.name}?'),
        content: const Text(
          'The employee will be removed from active directory and attendance selection.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repository.archiveEmployee(employee.id);
      if (mounted) await _load();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  void _showEmployee(EmployeeRecord employee, AuthUser user) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(employee.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detail('Code', employee.employeeCode),
            if (employee.jobTitle != null) _detail('Role', employee.jobTitle!),
            if (employee.department != null)
              _detail('Department', employee.department!),
            if (employee.email != null) _detail('Email', employee.email!),
            if (employee.phone != null) _detail('Phone', employee.phone!),
            if (employee.dateOfJoining != null)
              _detail('Joined', employee.dateOfJoining!),
            _detail('Status', employee.employmentStatus),
            if (user.can('employees.salary.view') &&
                employee.salaryAmount != null)
              _detail(
                'Salary',
                '${employee.salaryAmount} / ${employee.salaryFrequency ?? 'period'}',
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detail(String key, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text('$key: $value'),
  );

  void _showMessage(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));
}

class EmployeeFormScreen extends StatefulWidget {
  const EmployeeFormScreen({super.key, this.employee});
  final EmployeeRecord? employee;

  @override
  State<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends State<EmployeeFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  String _status = 'active';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final employee = widget.employee;
    _status = employee?.employmentStatus ?? 'active';
    _fields = {
      'employee_code': TextEditingController(
        text: employee?.employeeCode ?? '',
      ),
      'name': TextEditingController(text: employee?.name ?? ''),
      'job_title': TextEditingController(text: employee?.jobTitle ?? ''),
      'department': TextEditingController(text: employee?.department ?? ''),
      'phone': TextEditingController(text: employee?.phone ?? ''),
      'email': TextEditingController(text: employee?.email ?? ''),
    };
    if (context.read<AuthController>().user!.can('employees.salary.manage')) {
      _fields['salary_amount'] = TextEditingController(
        text: employee?.salaryAmount ?? '',
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.employee == null ? 'Add Employee' : 'Edit Employee'),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: Form(
          key: _form,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _field('employee_code', 'Employee code', required: true),
                  _field('name', 'Full name', required: true),
                  _field('job_title', 'Job title'),
                  _field('department', 'Department'),
                  _field('phone', 'Phone', keyboard: TextInputType.phone),
                  _field(
                    'email',
                    'Email',
                    keyboard: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: const InputDecoration(
                      labelText: 'Employment status',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'active', child: Text('Active')),
                      DropdownMenuItem(
                        value: 'inactive',
                        child: Text('Inactive'),
                      ),
                      DropdownMenuItem(
                        value: 'on_leave',
                        child: Text('On leave'),
                      ),
                      DropdownMenuItem(
                        value: 'terminated',
                        child: Text('Terminated'),
                      ),
                    ],
                    onChanged: (value) =>
                        setState(() => _status = value ?? _status),
                  ),
                  if (_fields.containsKey('salary_amount'))
                    _field(
                      'salary_amount',
                      'Salary amount',
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: _workRed)),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Saving...' : 'Save employee'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _field(
    String key,
    String label, {
    bool required = false,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextFormField(
      controller: _fields[key],
      keyboardType: keyboard,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.isEmpty) return 'This field is required.';
        if (key == 'salary_amount' &&
            text.isNotEmpty &&
            !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) {
          return 'Enter a valid amount with up to two decimals.';
        }
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      for (final entry in _fields.entries)
        entry.key: entry.value.text.trim().isEmpty
            ? null
            : entry.value.text.trim(),
      'employment_status': _status,
    };
    try {
      await context.read<WorkforceRepository>().saveEmployee(
        payload,
        id: widget.employee?.id,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _saving = false;
        });
      }
    }
  }
}

class LeaveManagementScreen extends StatefulWidget {
  const LeaveManagementScreen({super.key});

  @override
  State<LeaveManagementScreen> createState() => _LeaveManagementScreenState();
}

class _LeaveManagementScreenState extends State<LeaveManagementScreen> {
  List<LeaveRecord> _leaves = const [];
  bool _history = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await context.read<WorkforceRepository>().leaves();
      if (mounted) {
        setState(() {
          _leaves = rows;
          _loading = false;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    final visible = _leaves
        .where(
          (leave) =>
              _history ? leave.status != 'pending' : leave.status == 'pending',
        )
        .toList();
    final pendingCount = _leaves
        .where((leave) => leave.status == 'pending')
        .length;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Leave Requests',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButton: user.can('leaves.apply')
          ? FloatingActionButton.extended(
              onPressed: () => _edit(),
              icon: Icon(Icons.add),
              label: const Text('Apply leave'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Pending')),
                ButtonSegment(value: true, label: Text('History')),
              ],
              selected: {_history},
              onSelectionChanged: (selection) =>
                  setState(() => _history = selection.first),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _leaveStat('Pending', '$pendingCount', _workOrange),
                const SizedBox(width: 8),
                _leaveStat(
                  'Approved',
                  '${_leaves.where((leave) => leave.status == 'approved').length}',
                  _workGreen,
                ),
                const SizedBox(width: 8),
                _leaveStat(
                  'Rejected',
                  '${_leaves.where((leave) => leave.status == 'rejected').length}',
                  _workRed,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_loading && _leaves.isEmpty)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Card(
                child: ListTile(
                  title: Text(_error!),
                  trailing: IconButton(
                    onPressed: _load,
                    icon: Icon(Icons.refresh),
                  ),
                ),
              )
            else if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.all(35),
                child: Column(
                  children: [
                    Icon(
                      Icons.event_available_outlined,
                      size: 48,
                      color: _workMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _history
                          ? 'No leave history yet'
                          : 'No pending leave requests',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              )
            else
              for (final leave in visible)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _leaveCard(leave, user),
                ),
          ],
        ),
      ),
    );
  }

  Widget _leaveStat(String title, String count, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: _workLine),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Text(
            count,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 9,
              color: _workMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _leaveCard(LeaveRecord leave, AuthUser user) {
    final color = switch (leave.status) {
      'approved' => _workGreen,
      'rejected' => _workRed,
      _ => _workOrange,
    };
    final mayReview = user.can('leaves.approve') && leave.status == 'pending';
    final mayEdit = user.can('leaves.apply') && leave.status == 'pending';
    final days = _inclusiveDays(leave.startDate, leave.endDate);
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: _workLine),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Color(0xFFE6E8EB),
                  child: Icon(Icons.person_outline, color: _workMuted),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        leave.employeeName,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _workInk,
                        ),
                      ),
                      Text(
                        [leave.employeeCode, leave.jobTitle]
                            .where((value) => value?.isNotEmpty == true)
                            .join(' · '),
                        style: TextStyle(fontSize: 11, color: _workMuted),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(
                    _titleCase(leave.leaveType),
                    style: TextStyle(fontSize: 10, color: _workRed),
                  ),
                  backgroundColor: const Color(0xFFFFF0F1),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 17,
                    color: _workMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${leave.startDate} — ${leave.endDate}',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  Text(
                    '$days ${days == 1 ? 'day' : 'days'}',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              leave.reason,
              style: TextStyle(fontSize: 12, color: _workMuted),
            ),
            if (leave.reviewerNotes?.isNotEmpty == true) ...[
              const SizedBox(height: 7),
              Text(
                'Review: ${leave.reviewerNotes}',
                style: TextStyle(fontSize: 12, color: _workMuted),
              ),
            ],
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _titleCase(leave.status),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (mayEdit && !mayReview)
                  TextButton(
                    onPressed: () => _edit(leave),
                    child: const Text('Edit'),
                  ),
                if (mayReview) ...[
                  TextButton(
                    onPressed: () => _review(leave, false),
                    child: const Text(
                      'Reject',
                      style: TextStyle(color: _workRed),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => _review(leave, true),
                    child: const Text('Approve'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit([LeaveRecord? leave]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => LeaveFormScreen(leave: leave)),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _review(LeaveRecord leave, bool approve) async {
    final notes = TextEditingController();
    final repository = context.read<WorkforceRepository>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(approve ? 'Approve request?' : 'Reject request?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${leave.employeeName}: ${leave.startDate} to ${leave.endDate}',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: approve
                    ? 'Reviewer notes (optional)'
                    : 'Reason for rejection',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!approve && notes.text.trim().isEmpty) return;
              Navigator.pop(dialogContext, true);
            },
            child: Text(approve ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      notes.dispose();
      return;
    }
    try {
      await repository.reviewLeave(
        leave.id,
        approve: approve,
        notes: notes.text.trim(),
      );
      notes.dispose();
      if (mounted) await _load();
    } on ApiException catch (error) {
      notes.dispose();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }
}

class LeaveFormScreen extends StatefulWidget {
  const LeaveFormScreen({super.key, this.leave});
  final LeaveRecord? leave;

  @override
  State<LeaveFormScreen> createState() => _LeaveFormScreenState();
}

class _LeaveFormScreenState extends State<LeaveFormScreen> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  DateTime? _start;
  DateTime? _end;
  String _type = 'annual';
  int? _employeeId;
  List<EmployeeRecord> _employees = const [];
  bool _loadingEmployees = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final leave = widget.leave;
    if (leave != null) {
      _start = DateTime.tryParse(leave.startDate);
      _end = DateTime.tryParse(leave.endDate);
      _type = leave.leaveType;
      _employeeId = leave.employeeId;
      _reason.text = leave.reason;
    }
    final user = context.read<AuthController>().user!;
    if (user.can('leaves.approve') && user.can('employees.view')) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadEmployees());
    }
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees() async {
    setState(() => _loadingEmployees = true);
    try {
      final employees = await context.read<WorkforceRepository>().employees();
      if (mounted) {
        setState(() {
          _employees = employees;
          _employeeId ??= employees.isEmpty ? null : employees.first.id;
          _loadingEmployees = false;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loadingEmployees = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    final canChooseEmployee =
        user.can('leaves.approve') && user.can('employees.view');
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.leave == null ? 'Apply for Leave' : 'Edit Leave Request',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Form(
            key: _form,
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (canChooseEmployee) ...[
                      if (_loadingEmployees)
                        const LinearProgressIndicator()
                      else
                        DropdownButtonFormField<int>(
                          initialValue: _employeeId,
                          decoration: const InputDecoration(
                            labelText: 'Employee',
                            border: OutlineInputBorder(),
                          ),
                          items: _employees
                              .map(
                                (employee) => DropdownMenuItem(
                                  value: employee.id,
                                  child: Text(
                                    '${employee.name} (${employee.employeeCode})',
                                  ),
                                ),
                              )
                              .toList(),
                          validator: (value) =>
                              value == null ? 'Select an employee.' : null,
                          onChanged: (value) =>
                              setState(() => _employeeId = value),
                        ),
                      const SizedBox(height: 12),
                    ],
                    DropdownButtonFormField<String>(
                      initialValue: _type,
                      decoration: const InputDecoration(
                        labelText: 'Leave type',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'annual',
                          child: Text('Annual'),
                        ),
                        DropdownMenuItem(value: 'sick', child: Text('Sick')),
                        DropdownMenuItem(
                          value: 'personal',
                          child: Text('Personal'),
                        ),
                        DropdownMenuItem(
                          value: 'unpaid',
                          child: Text('Unpaid'),
                        ),
                        DropdownMenuItem(value: 'other', child: Text('Other')),
                      ],
                      onChanged: (value) =>
                          setState(() => _type = value ?? _type),
                    ),
                    const SizedBox(height: 12),
                    _dateButton(
                      'Start date',
                      _start,
                      (date) => setState(() => _start = date),
                    ),
                    const SizedBox(height: 12),
                    _dateButton(
                      'End date',
                      _end,
                      (date) => setState(() => _end = date),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _reason,
                      minLines: 3,
                      maxLines: 5,
                      validator: (value) => (value?.trim().length ?? 0) < 3
                          ? 'Enter a reason.'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Reason',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: TextStyle(color: _workRed)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(Icons.send_outlined),
                      label: Text(_saving ? 'Saving...' : 'Submit request'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateButton(
    String label,
    DateTime? value,
    ValueChanged<DateTime> onSelected,
  ) => OutlinedButton.icon(
    onPressed: () async {
      final date = await showDatePicker(
        context: context,
        initialDate: value ?? DateTime.now(),
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (date != null) onSelected(date);
    },
    icon: Icon(Icons.calendar_month_outlined),
    label: Text('$label: ${value == null ? 'Select' : _date(value)}'),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(50),
      alignment: Alignment.centerLeft,
    ),
  );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_start == null || _end == null) {
      setState(() => _error = 'Select both leave dates.');
      return;
    }
    if (_end!.isBefore(_start!)) {
      setState(() => _error = 'The end date cannot be before the start date.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final user = context.read<AuthController>().user!;
    final payload = <String, dynamic>{
      'leave_type': _type,
      'start_date': _date(_start!),
      'end_date': _date(_end!),
      'reason': _reason.text.trim(),
      if (user.can('leaves.approve') && _employeeId != null)
        'employee_id': _employeeId,
    };
    try {
      await context.read<WorkforceRepository>().saveLeave(
        payload,
        id: widget.leave?.id,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _saving = false;
        });
      }
    }
  }
}

String _date(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _titleCase(String value) => value
    .split('_')
    .map(
      (part) =>
          part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}',
    )
    .join(' ');

int _inclusiveDays(String start, String end) {
  final first = DateTime.tryParse(start);
  final last = DateTime.tryParse(end);
  if (first == null || last == null) return 0;
  return last.difference(first).inDays + 1;
}
