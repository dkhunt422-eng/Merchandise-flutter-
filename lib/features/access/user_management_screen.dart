import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import '../workforce/workforce_models.dart';
import '../workforce/workforce_repository.dart';
import 'access_models.dart';
import 'access_repository.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  AccessUserPage? _page;
  List<AccessRole> _roles = const [];
  List<EmployeeRecord> _employees = const [];
  bool _canLinkEmployee = false;
  final _search = TextEditingController();
  String? _error;
  bool _loading = true;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    final repository = context.read<AccessRepository>();
    final workforceRepository = context.read<WorkforceRepository>();
    final currentUser = context.read<AuthController>().user!;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final userPage = await repository.users(query: _search.text, page: page);
      final roles = currentUser.can('users.manage')
          ? await repository.roles()
          : _roles;
      final canLinkEmployee =
          currentUser.can('users.manage') && currentUser.can('employees.view');
      final employees = canLinkEmployee
          ? await workforceRepository.employees()
          : const <EmployeeRecord>[];
      if (!mounted) return;
      setState(() {
        _page = userPage;
        _roles = roles;
        _employees = employees;
        _canLinkEmployee = canLinkEmployee;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.watch<AuthController>().user!.can('users.manage');
    final users = _page?.users ?? const <ManagedUser>[];
    return Scaffold(
      appBar: AppBar(title: const Text('User Management')),
      body: RefreshIndicator(
        onRefresh: () => _load(page: _page?.currentPage ?? 1),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Search users',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_loading && _page == null)
              const Padding(
                padding: EdgeInsets.all(42),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _page == null)
              _errorCard(_error!, _load)
            else if (users.isEmpty)
              const Padding(
                padding: EdgeInsets.all(36),
                child: Center(child: Text('No user accounts found.')),
              )
            else ...[
              for (final user in users)
                Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                      ),
                    ),
                    title: Text(user.name),
                    subtitle: Text(
                      '${user.email}\n${user.roles.map((role) => role.name).join(', ')}\n${user.isActive ? 'Active' : 'Inactive'}${user.employeeName == null ? '' : ' · Employee: ${user.employeeName} (${user.employeeCode})'}',
                    ),
                    isThreeLine: true,
                    trailing: canManage
                        ? PopupMenuButton<String>(
                            enabled: !_working,
                            onSelected: (action) {
                              if (action == 'edit') _editUser(user);
                              if (action == 'archive') _archive(user);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit account'),
                              ),
                              PopupMenuItem(
                                value: 'archive',
                                child: Text('Archive account'),
                              ),
                            ],
                          )
                        : null,
                  ),
                ),
              if ((_page?.lastPage ?? 1) > 1) _pagination(),
              if (_error != null) _errorCard(_error!, _load),
            ],
            if (_loading && _page != null)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_working) const LinearProgressIndicator(),
          ],
        ),
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: _working ? null : () => _editUser(),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Add user'),
            )
          : null,
    );
  }

  Widget _pagination() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        onPressed: _page!.currentPage <= 1
            ? null
            : () => _load(page: _page!.currentPage - 1),
        icon: const Icon(Icons.chevron_left),
      ),
      Text('${_page!.currentPage} / ${_page!.lastPage}'),
      IconButton(
        onPressed: _page!.currentPage >= _page!.lastPage
            ? null
            : () => _load(page: _page!.currentPage + 1),
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );

  Widget _errorCard(String error, VoidCallback retry) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Text(error, textAlign: TextAlign.center),
          TextButton(onPressed: retry, child: const Text('Retry')),
        ],
      ),
    ),
  );

  Future<void> _editUser([ManagedUser? user]) async {
    final form = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ManagedUserDialog(
        user: user,
        roles: _roles,
        employees: _employees,
        allowEmployeeLink: _canLinkEmployee,
      ),
    );
    if (form == null || !mounted) return;
    final repository = context.read<AccessRepository>();
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await repository.saveUser(id: user?.id, data: form);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(user == null ? 'User created.' : 'User updated.'),
          ),
        );
        await _load(page: _page?.currentPage ?? 1);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _archive(ManagedUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive account?'),
        content: Text('${user.name} will no longer be able to sign in.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final repository = context.read<AccessRepository>();
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await repository.archiveUser(user.id);
      if (mounted) await _load(page: _page?.currentPage ?? 1);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }
}

class _ManagedUserDialog extends StatefulWidget {
  const _ManagedUserDialog({
    required this.user,
    required this.roles,
    required this.employees,
    required this.allowEmployeeLink,
  });

  final ManagedUser? user;
  final List<AccessRole> roles;
  final List<EmployeeRecord> employees;
  final bool allowEmployeeLink;

  @override
  State<_ManagedUserDialog> createState() => _ManagedUserDialogState();
}

class _ManagedUserDialogState extends State<_ManagedUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _password;
  late final TextEditingController _confirmation;
  late final Set<int> _roleIds;
  int? _employeeId;
  late bool _active;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _name = TextEditingController(text: user?.name ?? '');
    _email = TextEditingController(text: user?.email ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
    _password = TextEditingController();
    _confirmation = TextEditingController();
    _roleIds = user?.roles.map((role) => role.id).toSet() ?? {};
    _employeeId = user?.employeeId;
    _active = user?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.user == null ? 'Add user' : 'Edit user'),
    content: SizedBox(
      width: 440,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Name is required.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email address'),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
                      ? null
                      : 'Enter a valid email address.';
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                ),
              ),
              if (widget.user == null) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Initial password (12+ characters)',
                  ),
                  validator: (value) => (value ?? '').length >= 12
                      ? null
                      : 'Use at least 12 characters.',
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _confirmation,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm password',
                  ),
                  validator: (value) => value == _password.text
                      ? null
                      : 'Passwords do not match.',
                ),
              ] else ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New password (optional, 12+ characters)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _confirmation,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm new password',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'Roles',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              if (widget.roles.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text('No roles are available to assign.'),
                ),
              for (final role in widget.roles)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: _roleIds.contains(role.id),
                  title: Text(role.name),
                  onChanged: (selected) => setState(() {
                    if (selected == true) {
                      _roleIds.add(role.id);
                    } else {
                      _roleIds.remove(role.id);
                    }
                  }),
                ),
              if (widget.allowEmployeeLink) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: _employeeId,
                  decoration: const InputDecoration(
                    labelText: 'Linked employee',
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('No employee link'),
                    ),
                    for (final employee in widget.employees.where(
                      (employee) =>
                          employee.userId == null ||
                          employee.id == widget.user?.employeeId,
                    ))
                      DropdownMenuItem<int?>(
                        value: employee.id,
                        child: Text(
                          '${employee.name} (${employee.employeeCode})',
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _employeeId = value),
                ),
              ],
              if (widget.user != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Account active'),
                  value: _active,
                  onChanged: (value) => setState(() => _active = value),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Save')),
    ],
  );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_roleIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Assign at least one role.')),
      );
      return;
    }
    if (_password.text.isNotEmpty &&
        (_password.text.length < 12 || _confirmation.text != _password.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Confirm a password of at least 12 characters.'),
        ),
      );
      return;
    }

    Navigator.pop(context, <String, dynamic>{
      'name': _name.text.trim(),
      'email': _email.text.trim(),
      'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      'role_ids': _roleIds.toList(growable: false),
      if (widget.allowEmployeeLink) 'employee_id': _employeeId,
      if (widget.user == null || _active != widget.user!.isActive)
        'is_active': _active,
      if (widget.user == null || _password.text.isNotEmpty) ...{
        'password': _password.text,
        'password_confirmation': _confirmation.text,
      },
    });
  }
}
