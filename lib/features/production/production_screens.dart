import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/auth/auth_user.dart';
import '../../core/network/api_exception.dart';
import '../inventory/inventory_item.dart';
import '../inventory/inventory_repository.dart';
import '../workforce/workforce_models.dart';
import '../workforce/workforce_repository.dart';
import 'production_models.dart';
import 'production_repository.dart';

Color get _prodInk => appInk;
Color get _prodMuted => appMuted;
Color get _prodLine => appLine;
const _prodBlue = Color(0xFF2864FF);
const _prodGreen = Color(0xFF00B981);
const _prodOrange = Color(0xFFFF9800);
const _prodRed = Color(0xFFFF4050);

class ProductionJobsPage extends StatelessWidget {
  const ProductionJobsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Production jobs')),
    body: const ProductionJobsScreen(),
  );
}

class ProductionJobsScreen extends StatefulWidget {
  const ProductionJobsScreen({super.key});

  @override
  State<ProductionJobsScreen> createState() => _ProductionJobsScreenState();
}

class _ProductionJobsScreenState extends State<ProductionJobsScreen> {
  final _search = TextEditingController();
  List<ProductionJob> _jobs = const [];
  bool _loading = true;
  String? _error;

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final jobs = await context.read<ProductionRepository>().list(
        query: _search.text,
      );
      if (mounted) {
        setState(() {
          _jobs = jobs;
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
    final active = _jobs
        .where(
          (job) =>
              ['planned', 'in_progress', 'quality_check'].contains(job.status),
        )
        .length;
    final completed = _jobs.where((job) => job.status == 'completed').length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Production',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _prodInk,
                  ),
                ),
              ),
              if (user.can('production.create'))
                FilledButton.icon(
                  onPressed: () => _editJob(),
                  icon: Icon(Icons.add, size: 18),
                  label: const Text('New job'),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _search,
            onChanged: (_) => _load(),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search jobs by number or product',
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _productionStat('Active jobs', '$active', _prodBlue),
              const SizedBox(width: 9),
              _productionStat('Completed', '$completed', _prodGreen),
              const SizedBox(width: 9),
              _productionStat(
                'Quality check',
                '${_jobs.where((job) => job.status == 'quality_check').length}',
                _prodOrange,
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              children: [
                if (_loading && _jobs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(45),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  _errorCard(_error!, _load)
                else if (_jobs.isEmpty)
                  _empty(user.can('production.create'))
                else
                  for (final job in _jobs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _jobCard(job),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _productionStat(String label, String value, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: _prodLine),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _prodMuted,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _jobCard(ProductionJob job) {
    final color = _statusColor(job.status);
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: _prodLine),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openJob(job),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${job.jobNumber} · ${job.productName}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _prodInk,
                      ),
                    ),
                  ),
                  _statusChip(job.status, color),
                ],
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _info('Target', '${job.targetQuantity} units'),
                  _info('Weight', '${job.targetWeightG} g'),
                  _info('Materials', '${job.materials.length}'),
                ],
              ),
              if (job.assignments.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  job.assignments
                      .map((assignment) => assignment.name)
                      .join(', '),
                  style: TextStyle(fontSize: 11, color: _prodMuted),
                ),
              ],
              if (job.dueDate != null) ...[
                const SizedBox(height: 5),
                Text(
                  'Due ${job.dueDate}',
                  style: TextStyle(fontSize: 11, color: _prodMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _info(String label, String value) =>
      Text('$label: $value', style: TextStyle(fontSize: 11, color: _prodMuted));

  Widget _statusChip(String status, Color color) => Chip(
    label: Text(
      _human(status),
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
    ),
    visualDensity: VisualDensity.compact,
    backgroundColor: color.withValues(alpha: .1),
    side: BorderSide.none,
  );

  Widget _empty(bool canCreate) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 42, 20, 70),
    child: Column(
      children: [
        Icon(
          Icons.precision_manufacturing_outlined,
          size: 50,
          color: _prodMuted,
        ),
        const SizedBox(height: 12),
        const Text(
          'No production jobs',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        const SizedBox(height: 7),
        Text(
          'Production jobs are loaded from business records.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _prodMuted),
        ),
        if (canCreate) ...[
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _editJob(),
            icon: Icon(Icons.add),
            label: const Text('Create first job'),
          ),
        ],
      ],
    ),
  );

  Widget _errorCard(String error, VoidCallback retry) => Card(
    child: ListTile(
      title: Text(error),
      trailing: IconButton(onPressed: retry, icon: Icon(Icons.refresh)),
    ),
  );

  Future<void> _editJob([ProductionJob? job]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProductionJobFormScreen(job: job)),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _openJob(ProductionJob job) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductionJobDetailScreen(jobId: job.id),
      ),
    );
    if (mounted) await _load();
  }
}

class ProductionJobFormScreen extends StatefulWidget {
  const ProductionJobFormScreen({super.key, this.job});
  final ProductionJob? job;

  @override
  State<ProductionJobFormScreen> createState() =>
      _ProductionJobFormScreenState();
}

class _ProductionJobFormScreenState extends State<ProductionJobFormScreen> {
  final _form = GlobalKey<FormState>();
  final _jobNumber = TextEditingController();
  final _productName = TextEditingController();
  final _targetQuantity = TextEditingController();
  final _targetWeight = TextEditingController();
  final _notes = TextEditingController();
  final _stages = TextEditingController();
  List<InventoryItem> _inventory = const [];
  List<EmployeeRecord> _employees = const [];
  final Set<int> _assignedEmployeeIds = {};
  int? _finishedItemId;
  String _priority = 'normal';
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final job = widget.job;
    _jobNumber.text = job?.jobNumber ?? '';
    _productName.text = job?.productName ?? '';
    _targetQuantity.text = job?.targetQuantity ?? '0.000';
    _targetWeight.text = job?.targetWeightG ?? '0.000';
    _notes.text = job?.notes ?? '';
    _priority = job?.priority ?? 'normal';
    _finishedItemId = job?.finishedItemId;
    _stages.text = job?.stages.map((stage) => stage.name).join(', ') ?? '';
    _assignedEmployeeIds.addAll(
      job?.assignments.map((assignment) => assignment.employeeId) ??
          const <int>[],
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadChoices());
  }

  @override
  void dispose() {
    _jobNumber.dispose();
    _productName.dispose();
    _targetQuantity.dispose();
    _targetWeight.dispose();
    _notes.dispose();
    _stages.dispose();
    super.dispose();
  }

  Future<void> _loadChoices() async {
    try {
      final inventoryRepository = context.read<InventoryRepository>();
      final user = context.read<AuthController>().user!;
      final workforceRepository = context.read<WorkforceRepository>();
      final inventory = await inventoryRepository.list();
      final employees = user.can('employees.view')
          ? await workforceRepository.employees()
          : <EmployeeRecord>[];
      if (mounted) {
        setState(() {
          _inventory = inventory.items;
          _employees = employees;
          _finishedItemId ??= inventory.items.isEmpty
              ? null
              : inventory.items.first.id;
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.job == null ? 'New Production Job' : 'Edit Production Job',
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Form(
          key: _form,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_loading) const LinearProgressIndicator(),
                  _field(_jobNumber, 'Job number', required: true),
                  _field(_productName, 'Product name', required: true),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _finishedItemId,
                    decoration: const InputDecoration(
                      labelText: 'Finished inventory item',
                      border: OutlineInputBorder(),
                    ),
                    items: _inventory
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.id,
                            child: Text('${item.sku} · ${item.name}'),
                          ),
                        )
                        .toList(),
                    validator: (value) => value == null
                        ? 'Select a finished inventory item.'
                        : null,
                    onChanged: (value) =>
                        setState(() => _finishedItemId = value),
                  ),
                  _field(
                    _targetQuantity,
                    'Target quantity',
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  _field(
                    _targetWeight,
                    'Target net weight (g)',
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _priority,
                    decoration: const InputDecoration(
                      labelText: 'Priority',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'low', child: Text('Low')),
                      DropdownMenuItem(value: 'normal', child: Text('Normal')),
                      DropdownMenuItem(value: 'high', child: Text('High')),
                      DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                    ],
                    onChanged: (value) =>
                        setState(() => _priority = value ?? _priority),
                  ),
                  _field(_stages, 'Stages (comma separated)', required: false),
                  if (_employees.isNotEmpty) ...[
                    const SizedBox(height: 17),
                    const Text(
                      'Assigned employees',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    for (final employee in _employees)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(employee.name),
                        subtitle: Text(
                          '${employee.employeeCode} · ${employee.jobTitle ?? 'Employee'}',
                        ),
                        value: _assignedEmployeeIds.contains(employee.id),
                        onChanged: (selected) => setState(() {
                          if (selected == true) {
                            _assignedEmployeeIds.add(employee.id);
                          } else {
                            _assignedEmployeeIds.remove(employee.id);
                          }
                        }),
                      ),
                  ],
                  _field(_notes, 'Notes', maxLines: 3),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: _prodRed)),
                  ],
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: _saving || _loading ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Saving...' : 'Save job'),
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
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboard,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.isEmpty) return 'This field is required.';
        if ((identical(controller, _targetQuantity) ||
                identical(controller, _targetWeight)) &&
            text.isNotEmpty &&
            !RegExp(r'^\d+(\.\d{1,3})?$').hasMatch(text)) {
          return 'Enter a non-negative number with up to three decimals.';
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
    if (_finishedItemId == null) {
      setState(
        () => _error = 'Add or select an active finished inventory item.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      'job_number': _jobNumber.text.trim(),
      'product_name': _productName.text.trim(),
      'finished_item_id': _finishedItemId,
      'target_quantity': _targetQuantity.text.trim().isEmpty
          ? '0'
          : _targetQuantity.text.trim(),
      'target_net_weight_g': _targetWeight.text.trim().isEmpty
          ? '0'
          : _targetWeight.text.trim(),
      'priority': _priority,
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      'employee_ids': _assignedEmployeeIds.toList(),
      'stages': _stages.text
          .split(',')
          .map((stage) => stage.trim())
          .where((stage) => stage.isNotEmpty)
          .toList(),
    };
    try {
      await context.read<ProductionRepository>().save(
        payload,
        id: widget.job?.id,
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

class ProductionJobDetailScreen extends StatefulWidget {
  const ProductionJobDetailScreen({super.key, required this.jobId});
  final int jobId;

  @override
  State<ProductionJobDetailScreen> createState() =>
      _ProductionJobDetailScreenState();
}

class _ProductionJobDetailScreenState extends State<ProductionJobDetailScreen> {
  ProductionJob? _job;
  bool _loading = true;
  String? _error;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final job = await context.read<ProductionRepository>().get(widget.jobId);
      if (mounted) {
        setState(() {
          _job = job;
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
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    return Scaffold(
      appBar: AppBar(
        title: Text(_job?.jobNumber ?? 'Production Job'),
        actions: [
          if (_job?.status == 'planned' && user.can('production.update'))
            IconButton(
              tooltip: 'Edit job',
              onPressed: () => _editJob(_job!),
              icon: Icon(Icons.edit_outlined),
            ),
          if (_job?.status == 'planned' &&
              _job?.materials.isEmpty == true &&
              user.can('production.delete'))
            IconButton(
              tooltip: 'Archive job',
              onPressed: _archive,
              icon: Icon(Icons.archive_outlined),
            ),
        ],
      ),
      body: _loading && _job == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _job == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                ],
              ),
            )
          : _content(_job!, user),
    );
  }

  Widget _content(ProductionJob job, AuthUser user) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        _jobSummary(job),
        if (_error != null) Card(child: ListTile(title: Text(_error!))),
        const SizedBox(height: 17),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Materials',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            if (user.can('production.materials.manage') &&
                ['planned', 'in_progress'].contains(job.status))
              TextButton.icon(
                onPressed: _allocate,
                icon: Icon(Icons.add),
                label: const Text('Allocate'),
              ),
          ],
        ),
        if (job.materials.isEmpty)
          const Card(child: ListTile(title: Text('No materials allocated.')))
        else
          for (final line in job.materials) _materialCard(line, job, user),
        const SizedBox(height: 17),
        const Text(
          'Assigned employees',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        Card(
          child: job.assignments.isEmpty
              ? const ListTile(title: Text('No employees assigned.'))
              : Column(
                  children: [
                    for (final assignment in job.assignments)
                      ListTile(
                        leading: Icon(Icons.person_outline),
                        title: Text(assignment.name),
                        subtitle: Text(
                          '${assignment.code}${assignment.jobTitle == null ? '' : ' · ${assignment.jobTitle}'}',
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 17),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Stages',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            if (job.stages.isEmpty)
              Text('No stages', style: TextStyle(color: _prodMuted)),
          ],
        ),
        if (job.stages.isNotEmpty)
          Card(
            child: Column(
              children: [
                for (final stage in job.stages)
                  ListTile(
                    leading: CircleAvatar(
                      radius: 15,
                      child: Text('${stage.position}'),
                    ),
                    title: Text(stage.name),
                    subtitle: Text(_human(stage.status)),
                    trailing:
                        user.can('production.stages.manage') &&
                            job.status == 'in_progress'
                        ? PopupMenuButton<String>(
                            onSelected: (status) => _stageStatus(stage, status),
                            itemBuilder: (_) => [
                              if (stage.status == 'pending' ||
                                  stage.status == 'blocked')
                                const PopupMenuItem(
                                  value: 'in_progress',
                                  child: Text('Start / resume'),
                                ),
                              if (stage.status == 'in_progress')
                                const PopupMenuItem(
                                  value: 'completed',
                                  child: Text('Mark completed'),
                                ),
                              if (stage.status == 'completed')
                                const PopupMenuItem(
                                  value: 'in_progress',
                                  child: Text('Reopen for rework'),
                                ),
                              if (stage.status == 'pending' ||
                                  stage.status == 'in_progress')
                                const PopupMenuItem(
                                  value: 'blocked',
                                  child: Text('Mark blocked'),
                                ),
                            ],
                          )
                        : null,
                  ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        if (user.can('production.update') &&
            !['completed', 'cancelled'].contains(job.status))
          _statusActions(job),
        if (job.status == 'quality_check' &&
            user.can('production.materials.manage')) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _complete,
            icon: Icon(Icons.task_alt),
            label: const Text('Complete production'),
          ),
        ],
        if (job.status == 'completed') ...[
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(Icons.check_circle_outline, color: _prodGreen),
              title: const Text('Production completed'),
              subtitle: Text(
                'Produced ${job.actualQuantity} units · ${job.actualWeightG} g · wastage ${job.wastageWeightG} g',
              ),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _jobSummary(ProductionJob job) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
      side: BorderSide(color: _prodLine),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  job.productName,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
              ),
              _productionStatusChip(job.status, _statusColor(job.status)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Finished item: ${job.finishedItemName ?? 'Unknown inventory item'}',
            style: TextStyle(color: _prodMuted),
          ),
          const SizedBox(height: 7),
          Text(
            'Target: ${job.targetQuantity} units · ${job.targetWeightG} g',
            style: TextStyle(color: _prodMuted),
          ),
          Text(
            'Priority: ${_human(job.priority)}${job.dueDate == null ? '' : ' · Due ${job.dueDate}'}',
            style: TextStyle(color: _prodMuted),
          ),
          if (job.notes?.isNotEmpty == true) ...[
            const SizedBox(height: 7),
            Text(job.notes!, style: TextStyle(color: _prodMuted)),
          ],
        ],
      ),
    ),
  );

  Widget _materialCard(
    ProductionMaterial line,
    ProductionJob job,
    AuthUser user,
  ) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: _prodLine),
    ),
    child: ListTile(
      title: Text(
        '${line.sku} · ${line.name}',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        'Issued ${line.issuedQuantity} ${line.unit} / ${line.issuedWeightG} g\nConsumed ${line.consumedQuantity} / ${line.consumedWeightG} g · Returned ${line.returnedQuantity} / ${line.returnedWeightG} g',
      ),
      isThreeLine: true,
      trailing:
          user.can('production.materials.manage') &&
              ['in_progress', 'quality_check'].contains(job.status)
          ? IconButton(
              tooltip: 'Record material consumption',
              onPressed: () => _recordUse(line),
              icon: Icon(Icons.edit_note_outlined),
            )
          : null,
    ),
  );

  Widget _statusActions(ProductionJob job) {
    final choices = switch (job.status) {
      'planned' => const [
        ('in_progress', 'Start production'),
        ('cancelled', 'Cancel job'),
      ],
      'in_progress' => const [
        ('quality_check', 'Move to quality check'),
        ('cancelled', 'Cancel job'),
      ],
      'quality_check' => const [
        ('in_progress', 'Return to production'),
        ('cancelled', 'Cancel job'),
      ],
      _ => const <(String, String)>[],
    };
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final choice in choices)
          OutlinedButton.icon(
            onPressed: () => _changeStatus(job, choice.$1),
            icon: Icon(
              choice.$1 == 'cancelled'
                  ? Icons.cancel_outlined
                  : Icons.play_arrow,
            ),
            label: Text(choice.$2),
            style: OutlinedButton.styleFrom(
              foregroundColor: choice.$1 == 'cancelled' ? _prodRed : _prodBlue,
            ),
          ),
      ],
    );
  }

  Future<void> _allocate() async {
    List<InventoryItem> items;
    try {
      items = (await context.read<InventoryRepository>().list()).items;
    } on ApiException catch (error) {
      _message(error.message);
      return;
    }
    if (!mounted) return;
    if (items.isEmpty) {
      _message('Add inventory items before allocating production materials.');
      return;
    }
    var selectedId = items.first.id;
    final quantity = TextEditingController();
    final weight = TextEditingController();
    final notes = TextEditingController();
    final form = GlobalKey<FormState>();
    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Allocate material'),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selectedId,
                  decoration: const InputDecoration(
                    labelText: 'Inventory item',
                  ),
                  items: items
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.id,
                          child: Text('${item.sku} · ${item.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => selectedId = value ?? selectedId,
                ),
                TextFormField(
                  controller: quantity,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: _decimalValidator,
                  decoration: const InputDecoration(
                    labelText: 'Quantity to issue',
                  ),
                ),
                TextFormField(
                  controller: weight,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: _decimalValidator,
                  decoration: const InputDecoration(
                    labelText: 'Net weight (g)',
                  ),
                ),
                TextFormField(
                  controller: notes,
                  minLines: 2,
                  maxLines: 3,
                  validator: (value) => (value?.trim().length ?? 0) < 3
                      ? 'Enter an issue reason.'
                      : null,
                  decoration: const InputDecoration(labelText: 'Reason'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              Navigator.pop(dialogContext, {
                'inventory_item_id': selectedId,
                'quantity': quantity.text.trim(),
                'net_weight_g': weight.text.trim(),
                'notes': notes.text.trim(),
              });
            },
            child: const Text('Allocate'),
          ),
        ],
      ),
    );
    quantity.dispose();
    weight.dispose();
    notes.dispose();
    if (payload == null) return;
    await _perform(
      () =>
          context.read<ProductionRepository>().allocate(widget.jobId, payload),
    );
  }

  Future<void> _recordUse(ProductionMaterial line) async {
    final quantity = TextEditingController(text: line.consumedQuantity);
    final weight = TextEditingController(text: line.consumedWeightG);
    final form = GlobalKey<FormState>();
    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Record ${line.name} use'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Issued: ${line.issuedQuantity} ${line.unit} · ${line.issuedWeightG} g',
              ),
              TextFormField(
                controller: quantity,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _decimalValidator,
                decoration: const InputDecoration(
                  labelText: 'Total consumed quantity',
                ),
              ),
              TextFormField(
                controller: weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _decimalValidator,
                decoration: const InputDecoration(
                  labelText: 'Total consumed weight (g)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              Navigator.pop(dialogContext, {
                'consumed_quantity': quantity.text.trim(),
                'consumed_net_weight_g': weight.text.trim(),
              });
            },
            child: const Text('Save use'),
          ),
        ],
      ),
    );
    quantity.dispose();
    weight.dispose();
    if (payload == null) return;
    await _perform(
      () => context.read<ProductionRepository>().recordUse(
        widget.jobId,
        line.id,
        payload,
      ),
    );
  }

  Future<void> _changeStatus(ProductionJob job, String status) async {
    if (status == 'cancelled') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Cancel production job?'),
          content: const Text(
            'Unconsumed allocated materials will be returned to inventory.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep job'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Cancel job'),
            ),
          ],
        ),
      );
      if (yes != true) return;
    }
    await _perform(
      () => context.read<ProductionRepository>().setStatus(job.id, status),
    );
  }

  Future<void> _stageStatus(ProductionStage stage, String status) async {
    await _perform(
      () => context.read<ProductionRepository>().setStage(
        widget.jobId,
        stage.id,
        status,
      ),
    );
  }

  Future<void> _complete() async {
    final quantity = TextEditingController();
    final weight = TextEditingController();
    final wastage = TextEditingController(text: '0.000');
    final form = GlobalKey<FormState>();
    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Complete production'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: quantity,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _decimalValidator,
                decoration: const InputDecoration(
                  labelText: 'Actual finished quantity',
                ),
              ),
              TextFormField(
                controller: weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _decimalValidator,
                decoration: const InputDecoration(
                  labelText: 'Actual finished weight (g)',
                ),
              ),
              TextFormField(
                controller: wastage,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _decimalValidator,
                decoration: const InputDecoration(
                  labelText: 'Wastage weight (g)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              Navigator.pop(dialogContext, {
                'actual_quantity': quantity.text.trim(),
                'actual_net_weight_g': weight.text.trim(),
                'wastage_weight_g': wastage.text.trim(),
              });
            },
            child: const Text('Complete'),
          ),
        ],
      ),
    );
    quantity.dispose();
    weight.dispose();
    wastage.dispose();
    if (payload == null) return;
    await _perform(
      () =>
          context.read<ProductionRepository>().complete(widget.jobId, payload),
    );
  }

  Future<void> _archive() async {
    final repository = context.read<ProductionRepository>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive production job?'),
        content: const Text(
          'Only planned jobs without allocated material can be archived.',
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
    if (yes != true) return;
    try {
      await repository.archive(widget.jobId);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  Future<void> _editJob(ProductionJob job) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProductionJobFormScreen(job: job)),
    );
    if (changed == true && mounted) {
      await _load();
    }
  }

  Future<void> _perform(Future<ProductionJob> Function() action) async {
    try {
      await action();
      if (!mounted) return;
      await _load();
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

String? _decimalValidator(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Enter a value.';
  if (!RegExp(r'^\d+(\.\d{1,3})?$').hasMatch(text)) {
    return 'Enter a non-negative number with up to three decimals.';
  }
  return null;
}

Color _statusColor(String status) => switch (status) {
  'completed' => _prodGreen,
  'in_progress' => _prodBlue,
  'quality_check' => _prodOrange,
  'cancelled' => _prodRed,
  _ => _prodMuted,
};

Widget _productionStatusChip(String status, Color color) => Chip(
  label: Text(
    _human(status),
    style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
  ),
  visualDensity: VisualDensity.compact,
  backgroundColor: color.withValues(alpha: .1),
  side: BorderSide.none,
);

String _human(String value) => value
    .split('_')
    .map(
      (part) =>
          part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}',
    )
    .join(' ');
