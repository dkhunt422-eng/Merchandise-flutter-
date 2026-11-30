import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import 'party.dart';
import 'party_details_screen.dart';
import 'party_repository.dart';

class PartyDirectoryScreen extends StatefulWidget {
  const PartyDirectoryScreen({super.key, required this.kind});

  final PartyKind kind;

  @override
  State<PartyDirectoryScreen> createState() => _PartyDirectoryScreenState();
}

class _PartyDirectoryScreenState extends State<PartyDirectoryScreen> {
  final _search = TextEditingController();
  Timer? _searchDelay;
  PartyPage? _page;
  String? _error;
  bool _loading = true;

  bool get _isCustomer => widget.kind == PartyKind.customer;
  String get _title => _isCustomer ? 'Customers' : 'Suppliers';
  String get _singular => _isCustomer ? 'customer' : 'supplier';
  String get _viewPermission =>
      _isCustomer ? 'customers.view' : 'suppliers.view';
  String get _createPermission =>
      _isCustomer ? 'customers.create' : 'suppliers.create';
  String get _updatePermission =>
      _isCustomer ? 'customers.update' : 'suppliers.update';
  String get _deletePermission =>
      _isCustomer ? 'customers.delete' : 'suppliers.delete';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchDelay?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await context.read<PartyRepository>().list(
        widget.kind,
        query: _search.text,
        page: page,
      );
      if (!mounted) return;
      setState(() {
        _page = result;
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
    final user = context.watch<AuthController>().user!;
    if (!user.can(_viewPermission)) {
      return Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: const Center(
          child: Text('You do not have permission to view this directory.'),
        ),
      );
    }

    final records = _page?.records ?? const <PartyRecord>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(_title, style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      floatingActionButton: user.can(_createPermission)
          ? FloatingActionButton(
              onPressed: () => _edit(),
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              child: Icon(Icons.add),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => _load(page: _page?.currentPage ?? 1),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _search,
              onChanged: (_) {
                _searchDelay?.cancel();
                _searchDelay = Timer(
                  const Duration(milliseconds: 300),
                  () => _load(),
                );
              },
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search $_title by name, phone, or company',
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _search.clear();
                          _load();
                        },
                        icon: Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            if (_loading && _page == null)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _page == null)
              _statusCard(_error!, onRetry: _load)
            else if (records.isEmpty)
              _emptyState(user.can(_createPermission))
            else ...[
              Text(
                '$_title (${_page?.records.length ?? 0})',
                style: TextStyle(fontWeight: FontWeight.w700, color: appInk),
              ),
              const SizedBox(height: 12),
              for (final record in records)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _recordCard(
                    record,
                    user.can(_updatePermission),
                    user.can(_deletePermission),
                  ),
                ),
              if (_error != null)
                _statusCard(
                  _error!,
                  onRetry: () => _load(page: _page!.currentPage),
                ),
              if ((_page?.lastPage ?? 1) > 1) _pagination(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _emptyState(bool canCreate) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 40, 20, 80),
    child: Column(
      children: [
        Icon(
          _isCustomer ? Icons.people_outline : Icons.local_shipping_outlined,
          size: 54,
          color: appMuted,
        ),
        const SizedBox(height: 14),
        Text(
          _search.text.isEmpty ? 'No $_title yet' : 'No matching $_title',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        const SizedBox(height: 8),
        Text(
          _search.text.isEmpty
              ? 'Add a $_singular to keep contact details in one place.'
              : 'Try a different name, company, or phone number.',
          textAlign: TextAlign.center,
          style: TextStyle(color: appMuted),
        ),
        if (canCreate && _search.text.isEmpty) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _edit(),
            icon: Icon(Icons.add),
            label: Text('Add $_singular'),
          ),
        ],
      ],
    ),
  );

  Widget _recordCard(PartyRecord record, bool canEdit, bool canDelete) {
    final location = [
      record.city,
      record.state,
    ].where((v) => v != null && v.trim().isNotEmpty).join(', ');
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: appLine),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _details(record),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFEEF0FF),
                child: Text(
                  record.name.isEmpty ? '?' : record.name[0].toUpperCase(),
                  style: TextStyle(
                    color: Color(0xFF655BFF),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.name,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (record.companyName?.isNotEmpty == true)
                      Text(
                        record.companyName!,
                        style: TextStyle(fontSize: 12, color: appMuted),
                      ),
                    if (record.phone?.isNotEmpty == true)
                      Text(
                        record.phone!,
                        style: TextStyle(fontSize: 12, color: appMuted),
                      ),
                    if (location.isNotEmpty)
                      Text(
                        location,
                        style: TextStyle(fontSize: 12, color: appMuted),
                      ),
                    if (record.customerType != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          record.customerType!.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF2864FF),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (canEdit || canDelete)
                PopupMenuButton<String>(
                  onSelected: (value) =>
                      value == 'edit' ? _edit(record) : _confirmDelete(record),
                  itemBuilder: (_) => [
                    if (canEdit)
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    if (canDelete)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Archive'),
                      ),
                  ],
                )
              else
                Icon(Icons.chevron_right, color: appMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pagination() {
    final current = _page!.currentPage;
    final last = _page!.lastPage;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: current > 1 ? () => _load(page: current - 1) : null,
          icon: Icon(Icons.chevron_left),
        ),
        Text('$current of $last'),
        IconButton(
          onPressed: current < last ? () => _load(page: current + 1) : null,
          icon: Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  Widget _statusCard(String text, {required VoidCallback onRetry}) => Card(
    color: Theme.of(context).colorScheme.surface,
    child: ListTile(
      title: Text(text, style: TextStyle(color: appMuted)),
      trailing: IconButton(onPressed: onRetry, icon: Icon(Icons.refresh)),
    ),
  );

  Future<void> _edit([PartyRecord? record]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PartyFormScreen(kind: widget.kind, record: record),
      ),
    );
    if (saved == true && mounted) await _load(page: 1);
  }

  Future<void> _confirmDelete(PartyRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Archive ${record.name}?'),
        content: Text(
          'This will archive the $_singular from the active directory.',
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
    if (confirmed != true || !mounted) return;
    try {
      await context.read<PartyRepository>().delete(widget.kind, record.id);
      if (mounted) await _load(page: _page?.currentPage ?? 1);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _details(PartyRecord record) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PartyDetailsScreen(
          kind: widget.kind,
          party: record,
          onEdit: () => Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) =>
                  PartyFormScreen(kind: widget.kind, record: record),
            ),
          ),
        ),
      ),
    );
    if (updated == true && mounted) await _load(page: _page?.currentPage ?? 1);
  }
}

class PartyFormScreen extends StatefulWidget {
  const PartyFormScreen({super.key, required this.kind, this.record});

  final PartyKind kind;
  final PartyRecord? record;

  @override
  State<PartyFormScreen> createState() => _PartyFormScreenState();
}

class _PartyFormScreenState extends State<PartyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  late String _customerType;
  bool _saving = false;
  String? _error;

  bool get _isCustomer => widget.kind == PartyKind.customer;
  String get _title =>
      '${widget.record == null ? 'Add' : 'Edit'} ${_isCustomer ? 'Customer' : 'Supplier'}';

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    _customerType = record?.customerType ?? 'retail';
    _fields = {
      'name': TextEditingController(text: record?.name ?? ''),
      'company_name': TextEditingController(text: record?.companyName ?? ''),
      'phone': TextEditingController(text: record?.phone ?? ''),
      'email': TextEditingController(text: record?.email ?? ''),
      'tax_id': TextEditingController(text: record?.taxId ?? ''),
      'address': TextEditingController(text: record?.address ?? ''),
      'city': TextEditingController(text: record?.city ?? ''),
      'state': TextEditingController(text: record?.state ?? ''),
      'postal_code': TextEditingController(text: record?.postalCode ?? ''),
      'notes': TextEditingController(text: record?.notes ?? ''),
    };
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
    appBar: AppBar(title: Text(_title)),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Form(
          key: _formKey,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _textField('name', 'Name', required: true),
                  if (_isCustomer)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: DropdownButtonFormField<String>(
                        initialValue: _customerType,
                        decoration: const InputDecoration(
                          labelText: 'Customer type',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'retail',
                            child: Text('Retail'),
                          ),
                          DropdownMenuItem(
                            value: 'wholesale',
                            child: Text('Wholesale'),
                          ),
                          DropdownMenuItem(
                            value: 'other',
                            child: Text('Other'),
                          ),
                        ],
                        onChanged: (value) => setState(
                          () => _customerType = value ?? _customerType,
                        ),
                      ),
                    ),
                  _textField('company_name', 'Company name'),
                  _textField(
                    'phone',
                    'Phone number',
                    keyboardType: TextInputType.phone,
                  ),
                  _textField(
                    'email',
                    'Email address',
                    keyboardType: TextInputType.emailAddress,
                  ),
                  _textField('tax_id', 'Tax ID'),
                  _textField('address', 'Address', maxLines: 3),
                  _textField('city', 'City'),
                  _textField('state', 'State'),
                  _textField('postal_code', 'Postal code'),
                  _textField('notes', 'Notes', maxLines: 3),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: Color(0xFFD32F2F))),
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
                    label: Text(_saving ? 'Saving...' : 'Save'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _textField(
    String key,
    String label, {
    bool required = false,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextFormField(
      controller: _fields[key],
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.isEmpty) return 'Enter a name.';
        if (key == 'email' &&
            text.isNotEmpty &&
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
          return 'Enter a valid email address.';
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
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      for (final entry in _fields.entries)
        entry.key: entry.value.text.trim().isEmpty
            ? null
            : entry.value.text.trim(),
      if (_isCustomer) 'customer_type': _customerType,
    };
    try {
      final repository = context.read<PartyRepository>();
      if (widget.record == null) {
        await repository.create(widget.kind, payload);
      } else {
        await repository.update(widget.kind, widget.record!.id, payload);
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    }
  }
}
