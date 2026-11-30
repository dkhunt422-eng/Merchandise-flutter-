import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import 'access_models.dart';
import 'access_repository.dart';

class RoleManagementScreen extends StatefulWidget {
  const RoleManagementScreen({super.key});

  @override
  State<RoleManagementScreen> createState() => _RoleManagementScreenState();
}

class _RoleManagementScreenState extends State<RoleManagementScreen> {
  List<AccessRole> _roles = const [];
  List<AccessPermission> _permissions = const [];
  String? _error;
  bool _loading = true;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final repository = context.read<AccessRepository>();
    final canManage = context.read<AuthController>().user!.can('roles.manage');
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        repository.roles(),
        if (canManage) repository.permissions(),
      ]);
      if (!mounted) return;
      setState(() {
        _roles = results.first as List<AccessRole>;
        if (results.length > 1) {
          _permissions = results[1] as List<AccessPermission>;
        }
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
    final canManage = context.watch<AuthController>().user!.can('roles.manage');
    return Scaffold(
      appBar: AppBar(title: const Text('Roles & Permissions')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Permissions are enforced by the API for every protected operation.',
              style: TextStyle(color: appMuted),
            ),
            const SizedBox(height: 14),
            if (_loading && _roles.isEmpty)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _roles.isEmpty)
              _errorCard(_error!, _load)
            else if (_roles.isEmpty)
              const Padding(
                padding: EdgeInsets.all(36),
                child: Center(child: Text('No roles are configured.')),
              )
            else ...[
              for (final role in _roles)
                Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ExpansionTile(
                    title: Text(
                      role.name,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${role.usersCount} assigned users · ${role.permissions.length} permissions',
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      if (role.description?.isNotEmpty ?? false)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              role.description!,
                              style: TextStyle(color: appMuted),
                            ),
                          ),
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final permission in role.permissions)
                              Chip(
                                label: Text(
                                  permission.slug,
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (canManage)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: _working
                                  ? null
                                  : () => _editRole(role),
                              icon: Icon(Icons.edit_outlined),
                              label: const Text('Edit role'),
                            ),
                            if (role.slug != 'admin')
                              IconButton(
                                onPressed: _working || role.usersCount > 0
                                    ? null
                                    : () => _deleteRole(role),
                                tooltip: role.usersCount > 0
                                    ? 'Reassign users before deleting'
                                    : 'Delete role',
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: Color(0xFFE64755),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              if (_error != null) _errorCard(_error!, _load),
            ],
            if (_loading && _roles.isNotEmpty)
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
              onPressed: _working ? null : () => _editRole(),
              icon: Icon(Icons.add),
              label: const Text('Create role'),
            )
          : null,
    );
  }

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

  Future<void> _editRole([AccessRole? role]) async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _RoleDialog(role: role, permissions: _permissions),
    );
    if (data == null || !mounted) return;
    final repository = context.read<AccessRepository>();
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await repository.saveRole(id: role?.id, data: data);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(role == null ? 'Role created.' : 'Role updated.'),
          ),
        );
        await _load();
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _deleteRole(AccessRole role) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete role?'),
        content: Text('Delete ${role.name}? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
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
      await repository.deleteRole(role.id);
      if (mounted) await _load();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }
}

class _RoleDialog extends StatefulWidget {
  const _RoleDialog({required this.role, required this.permissions});

  final AccessRole? role;
  final List<AccessPermission> permissions;

  @override
  State<_RoleDialog> createState() => _RoleDialogState();
}

class _RoleDialogState extends State<_RoleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _slug;
  late final TextEditingController _description;
  late final Set<int> _permissionIds;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.role?.name ?? '');
    _slug = TextEditingController(text: widget.role?.slug ?? '');
    _description = TextEditingController(text: widget.role?.description ?? '');
    _permissionIds =
        widget.role?.permissions.map((permission) => permission.id).toSet() ??
        {};
  }

  @override
  void dispose() {
    _name.dispose();
    _slug.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modules = <String, List<AccessPermission>>{};
    for (final permission in widget.permissions) {
      modules.putIfAbsent(permission.module, () => []).add(permission);
    }
    return AlertDialog(
      title: Text(
        widget.role == null ? 'Create role' : 'Edit ${widget.role!.name}',
      ),
      content: SizedBox(
        width: 560,
        height: 560,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Role name'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a role name.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _slug,
                enabled: widget.role == null,
                decoration: const InputDecoration(labelText: 'Role key'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a role key.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _description,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Permissions',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: ListView(
                  children: [
                    for (final entry in modules.entries) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 4),
                        child: Text(
                          entry.key.replaceAll('_', ' ').toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: appMuted,
                          ),
                        ),
                      ),
                      for (final permission in entry.value)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          value: _permissionIds.contains(permission.id),
                          title: Text(permission.name),
                          subtitle: Text(permission.slug),
                          onChanged: (selected) => setState(() {
                            if (selected == true) {
                              _permissionIds.add(permission.id);
                            } else {
                              _permissionIds.remove(permission.id);
                            }
                          }),
                        ),
                    ],
                  ],
                ),
              ),
            ],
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
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final name = _name.text.trim();
    final slug = widget.role == null
        ? (_slug.text.trim().isEmpty
              ? name
                    .toLowerCase()
                    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
                    .replaceAll(RegExp(r'^-|-$'), '')
              : _slug.text.trim())
        : widget.role!.slug;
    Navigator.pop(context, <String, dynamic>{
      'name': name,
      if (widget.role == null) 'slug': slug,
      'description': _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      'permission_ids': _permissionIds.toList(growable: false),
    });
  }
}
