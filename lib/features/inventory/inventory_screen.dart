import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import 'inventory_categories_screen.dart';
import 'inventory_item.dart';
import 'inventory_repository.dart';

Color get _ink => appInk;
Color get _muted => appMuted;
Color get _line => appLine;
const _blue = Color(0xFF2864FF);
const _orange = Color(0xFFFF9800);
const _red = Color(0xFFFF4050);

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _search = TextEditingController();
  List<InventoryItem> _items = const [];
  bool _loading = true;
  String? _error;
  int _currentPage = 1;
  int _lastPage = 1;
  int _requestNumber = 0;
  Timer? _searchTimer;

  InventoryRepository get _repository => context.read<InventoryRepository>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    final request = ++_requestNumber;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _repository.list(query: _search.text, page: page);
      if (!mounted || request != _requestNumber) return;
      setState(() {
        _items = result.items;
        _currentPage = result.currentPage;
        _lastPage = result.lastPage;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted || request != _requestNumber) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _requestNumber) return;
      setState(() {
        _error = 'Inventory could not be loaded.';
        _loading = false;
      });
    }
  }

  void _searchChanged(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 350), () => _load());
  }

  Future<void> _openForm([InventoryItem? item]) async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => AddItemScreen(item: item)));
    if (saved == true && mounted) _load(page: _currentPage);
  }

  void _openCategories() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const InventoryCategoriesScreen(),
      ),
    );
  }

  Future<void> _confirmDelete(InventoryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive inventory item?'),
        content: Text(
          '${item.name} (${item.sku}) will be removed from active stock lists. Its transaction history will remain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.delete(item.id);
      if (mounted) {
        _showMessage('Inventory item archived.');
        _load(page: _currentPage);
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _showHistory(InventoryItem item) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => InventoryHistorySheet(repository: _repository, item: item),
  );

  Future<void> _adjustStock(InventoryItem item) async {
    final quantity = TextEditingController(text: '0');
    final weight = TextEditingController(text: '0');
    final notes = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Adjust ${item.name} stock'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _formField(
                    'Quantity change',
                    quantity,
                    decimal: true,
                    required: true,
                    signed: true,
                  ),
                  _formField(
                    'Net weight change (g)',
                    weight,
                    decimal: true,
                    required: true,
                    signed: true,
                  ),
                  _formField('Reason', notes, required: true, maxLines: 2),
                  Text(
                    'Use a negative value to remove stock. The server prevents negative balances.',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (formKey.currentState?.validate() != true) return;
                      final q = num.parse(quantity.text);
                      final w = num.parse(weight.text);
                      if (q == 0 && w == 0) {
                        _showMessage(
                          'Enter a non-zero quantity or weight change.',
                        );
                        return;
                      }
                      setDialogState(() => saving = true);
                      try {
                        await _repository.adjust(
                          item.id,
                          quantityDelta: quantity.text.trim(),
                          netWeightDeltaG: weight.text.trim(),
                          notes: notes.text.trim(),
                        );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        if (mounted) {
                          _showMessage('Stock adjusted.');
                          _load(page: _currentPage);
                        }
                      } on ApiException catch (error) {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);
                        }
                        if (mounted) _showMessage(error.message);
                      }
                    },
              child: saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save adjustment'),
            ),
          ],
        ),
      ),
    );
    quantity.dispose();
    weight.dispose();
    notes.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    final lowStock = _items.where((item) => item.isLowStock).length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: TextField(
            controller: _search,
            onChanged: _searchChanged,
            decoration: InputDecoration(
              hintText: 'Search by name, SKU or material...',
              prefixIcon: Icon(Icons.search_rounded),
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
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: _summary(
                  'Items on this page',
                  '${_items.length}',
                  _blue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: _summary('Low stock', '$lowStock', _orange)),
              const SizedBox(width: 8),
              if (user.can('inventory.categories.manage'))
                IconButton(
                  tooltip: 'Manage categories',
                  onPressed: _openCategories,
                  icon: Icon(Icons.category_outlined),
                ),
              if (user.can('inventory.create'))
                IconButton.filled(
                  tooltip: 'Add inventory item',
                  onPressed: () => _openForm(),
                  icon: Icon(Icons.add),
                ),
            ],
          ),
        ),
        Expanded(child: _content()),
        if (!_loading && _lastPage > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Previous page',
                  onPressed: _currentPage > 1
                      ? () => _load(page: _currentPage - 1)
                      : null,
                  icon: Icon(Icons.chevron_left),
                ),
                Text(
                  'Page $_currentPage of $_lastPage',
                  style: TextStyle(color: _muted),
                ),
                IconButton(
                  tooltip: 'Next page',
                  onPressed: _currentPage < _lastPage
                      ? () => _load(page: _currentPage + 1)
                      : null,
                  icon: Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _content() {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 34, color: _muted),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _load,
                icon: Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: 80),
            Icon(Icons.inventory_2_outlined, size: 42, color: _muted),
            SizedBox(height: 14),
            Center(
              child: Text(
                'No inventory items found.',
                style: TextStyle(color: _muted),
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
        itemCount: _items.length,
        itemBuilder: (context, index) => _itemCard(_items[index]),
      ),
    );
  }

  Widget _itemCard(InventoryItem item) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x06000000),
          blurRadius: 3,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF0FF),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(Icons.inventory_2_outlined, color: _blue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: TextStyle(fontWeight: FontWeight.w700, color: _ink),
              ),
              const SizedBox(height: 3),
              Text(
                '${item.sku} · ${item.categoryName ?? item.materialType ?? 'Uncategorized'}',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
              const SizedBox(height: 4),
              Text(
                '${item.netWeightOnHandG} g net · ${item.quantityOnHand} ${item.unit}',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              if (item.isLowStock)
                const Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Text(
                    'LOW STOCK',
                    style: TextStyle(
                      color: _orange,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_itemActions().isNotEmpty)
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'edit':
                  _openForm(item);
                case 'adjust':
                  _adjustStock(item);
                case 'history':
                  _showHistory(item);
                case 'delete':
                  _confirmDelete(item);
              }
            },
            itemBuilder: (_) => _itemActions(),
          ),
      ],
    ),
  );

  List<PopupMenuEntry<String>> _itemActions() {
    final user = context.read<AuthController>().user!;
    return [
      if (user.can('inventory.update'))
        const PopupMenuItem(value: 'edit', child: Text('Edit details')),
      if (user.can('inventory.adjust'))
        const PopupMenuItem(value: 'adjust', child: Text('Adjust stock')),
      const PopupMenuItem(value: 'history', child: Text('Stock history')),
      if (user.can('inventory.delete'))
        const PopupMenuItem(value: 'delete', child: Text('Archive item')),
    ];
  }

  Widget _summary(String label, String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: _muted, fontSize: 11)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
      ],
    ),
  );
}

class InventoryHistorySheet extends StatefulWidget {
  const InventoryHistorySheet({
    super.key,
    required this.repository,
    required this.item,
  });

  final InventoryRepository repository;
  final InventoryItem item;

  @override
  State<InventoryHistorySheet> createState() => _InventoryHistorySheetState();
}

class _InventoryHistorySheetState extends State<InventoryHistorySheet> {
  InventoryMovementPage? _page;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.repository.transactions(
        widget.item.id,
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
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .72,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.item.name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  Text(
                    'Stock movement history · ${widget.item.sku}',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1),
          Expanded(child: _body()),
          if ((_page?.lastPage ?? 1) > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: (_page?.currentPage ?? 1) > 1
                      ? () => _load(page: _page!.currentPage - 1)
                      : null,
                  icon: Icon(Icons.chevron_left),
                ),
                Text(
                  'Page ${_page?.currentPage} of ${_page?.lastPage}',
                  style: TextStyle(color: _muted),
                ),
                IconButton(
                  onPressed: (_page?.currentPage ?? 1) < (_page?.lastPage ?? 1)
                      ? () => _load(page: _page!.currentPage + 1)
                      : null,
                  icon: Icon(Icons.chevron_right),
                ),
              ],
            ),
        ],
      ),
    ),
  );

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted),
            ),
            TextButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }
    final movements = _page?.movements ?? const <InventoryMovement>[];
    if (movements.isEmpty) {
      return const Center(child: Text('No stock movements recorded yet.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: movements.length,
      separatorBuilder: (_, _) => Divider(height: 1),
      itemBuilder: (context, index) {
        final movement = movements[index];
        final detailParts = <String>[
          if (movement.notes?.isNotEmpty == true) movement.notes!,
          if (movement.referenceCode?.isNotEmpty == true)
            'Ref: ${movement.referenceCode}',
          if (movement.userName?.isNotEmpty == true) 'By ${movement.userName}',
          if (movement.createdAt != null)
            movement.createdAt!.toLocal().toString().substring(0, 16),
        ];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFEAF0FF),
            child: Icon(Icons.swap_vert, color: _blue),
          ),
          title: Text(
            movement.type.replaceAll('_', ' ').toUpperCase(),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          subtitle: Text(detailParts.join(' · ')),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                movement.quantityDelta,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                '${movement.netWeightDeltaG} g',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key, this.item, this.onSaved});

  final InventoryItem? item;
  final VoidCallback? onSaved;

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  List<InventoryCategory> _categories = const [];
  int? _categoryId;
  String _unit = 'g';
  bool _loadingCategories = true;
  bool _saving = false;
  String? _categoryError;

  bool get _editing => widget.item != null;
  InventoryRepository get _repository => context.read<InventoryRepository>();
  bool get _canManageRates =>
      context.read<AuthController>().user?.can('inventory.rates.manage') ??
      false;
  bool get _canViewRates {
    final user = context.read<AuthController>().user;
    return _canManageRates ||
        user?.can('inventory.rates.view') == true ||
        user?.can('finance.view') == true;
  }

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _fields = {
      'sku': TextEditingController(text: item?.sku ?? ''),
      'name': TextEditingController(text: item?.name ?? ''),
      'material': TextEditingController(text: item?.materialType ?? 'Silver'),
      'purity': TextEditingController(text: item?.purityPercent ?? ''),
      'gross': TextEditingController(text: item?.grossWeightG ?? ''),
      'net': TextEditingController(text: item?.netWeightG ?? ''),
      'quantity': TextEditingController(),
      'openingWeight': TextEditingController(),
      'reorder': TextEditingController(text: item?.reorderLevel ?? '0'),
      'purchase': TextEditingController(text: item?.purchaseRate ?? ''),
      'sale': TextEditingController(text: item?.saleRate ?? ''),
      'making': TextEditingController(text: item?.makingCharge ?? '0'),
      'wastage': TextEditingController(text: item?.wastagePercent ?? '0'),
      'notes': TextEditingController(text: item?.notes ?? ''),
    };
    _categoryId = item?.categoryId;
    _unit = item?.unit ?? 'g';
    _loadCategories();
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _repository.categories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        if (_categoryId != null &&
            !_categories.any((category) => category.id == _categoryId)) {
          _categoryId = null;
        }
        _loadingCategories = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _categoryError = error.message;
        _loadingCategories = false;
      });
    }
  }

  Future<void> _addCategory() async {
    final formKey = GlobalKey<FormState>();
    var name = '';
    final categoryName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add inventory category'),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: name,
            autofocus: true,
            maxLength: 100,
            onSaved: (value) => name = value?.trim() ?? '',
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter a category name.'
                : null,
            decoration: const InputDecoration(labelText: 'Category name'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() == true) {
                formKey.currentState!.save();
                Navigator.pop(dialogContext, name);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (categoryName == null) return;
    try {
      final category = await _repository.createCategory(categoryName);
      if (!mounted) return;
      setState(() {
        _categories = [..._categories, category]
          ..sort((a, b) => a.name.compareTo(b.name));
        _categoryId = category.id;
      });
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _save() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _saving = true);
    final payload = InventoryItem.toPayload(
      categoryId: _categoryId,
      sku: _fields['sku']!.text,
      name: _fields['name']!.text,
      materialType: _fields['material']!.text,
      purityPercent: _fields['purity']!.text,
      unit: _unit,
      grossWeightG: _fields['gross']!.text,
      netWeightG: _fields['net']!.text,
      reorderLevel: _fields['reorder']!.text,
      purchaseRate: _fields['purchase']!.text,
      saleRate: _fields['sale']!.text,
      makingCharge: _fields['making']!.text,
      wastagePercent: _fields['wastage']!.text,
      notes: _fields['notes']!.text,
      openingQuantity: _editing ? null : _fields['quantity']!.text,
      openingNetWeightG: _editing ? null : _fields['openingWeight']!.text,
    );
    if (!_canManageRates) {
      payload.remove('purchase_rate');
      payload.remove('sale_rate');
      payload.remove('making_charge');
      payload.remove('wastage_percent');
    }
    try {
      if (_editing) {
        await _repository.update(widget.item!.id, payload);
      } else {
        await _repository.create(payload);
      }
      widget.onSaved?.call();
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        final validationMessages = error.fieldErrors.values
            .expand((messages) => messages)
            .toList();
        _showMessage(
          validationMessages.isEmpty ? error.message : validationMessages.first,
        );
      }
    }
  }

  String? _validateNumber(
    String? value, {
    bool required = false,
    int decimalPlaces = 3,
  }) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) return required ? 'Required.' : null;
    final pattern = decimalPlaces == 2
        ? r'^\d+(\.\d{1,2})?$'
        : r'^\d+(\.\d{1,3})?$';
    if (!RegExp(pattern).hasMatch(input)) {
      return 'Enter a valid number (up to 3 decimal places).';
    }
    return null;
  }

  Widget _field(
    String label,
    String key, {
    bool required = false,
    bool decimal = false,
    int decimalPlaces = 3,
    int lines = 1,
    bool enabled = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _fields[key],
          enabled: enabled,
          maxLines: lines,
          keyboardType: decimal
              ? const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                )
              : TextInputType.text,
          validator: decimal
              ? (value) => _validateNumber(
                  value,
                  required: required,
                  decimalPlaces: decimalPlaces,
                )
              : (value) {
                  if (required && (value == null || value.trim().isEmpty)) {
                    return 'Required.';
                  }
                  return null;
                },
          decoration: InputDecoration(hintText: label),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_editing ? 'Edit Inventory Item' : 'Add Inventory Item'),
    ),
    body: SafeArea(
      top: false,
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field('SKU / Item Code', 'sku', required: true),
            _field('Item Name', 'name', required: true),
            _field('Material Type', 'material'),
            _field('Purity (%)', 'purity', decimal: true),
            if (_loadingCategories)
              const Padding(
                padding: EdgeInsets.all(12),
                child: LinearProgressIndicator(),
              )
            else if (_categoryError != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _categoryError!,
                  style: TextStyle(color: _red, fontSize: 12),
                ),
                trailing: IconButton(
                  onPressed: _loadCategories,
                  icon: Icon(Icons.refresh),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      key: ValueKey<int?>(_categoryId),
                      initialValue: _categoryId,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('No category'),
                        ),
                        ..._categories.map(
                          (category) => DropdownMenuItem<int?>(
                            value: category.id,
                            child: Text(category.name),
                          ),
                        ),
                      ],
                      onChanged: (value) => setState(() => _categoryId = value),
                    ),
                  ),
                  if (context.watch<AuthController>().user?.can(
                        'inventory.categories.manage',
                      ) ??
                      false)
                    IconButton(
                      tooltip: 'Add category',
                      onPressed: _addCategory,
                      icon: Icon(Icons.add_circle_outline, color: _blue),
                    ),
                ],
              ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _unit,
              decoration: const InputDecoration(labelText: 'Unit of measure'),
              items: const [
                DropdownMenuItem(value: 'g', child: Text('Grams (g)')),
                DropdownMenuItem(value: 'kg', child: Text('Kilograms (kg)')),
                DropdownMenuItem(value: 'piece', child: Text('Piece')),
                DropdownMenuItem(value: 'pair', child: Text('Pair')),
                DropdownMenuItem(value: 'set', child: Text('Set')),
              ],
              onChanged: (value) => setState(() => _unit = value ?? _unit),
            ),
            const SizedBox(height: 14),
            _field('Gross weight per unit (g)', 'gross', decimal: true),
            _field('Net weight per unit (g)', 'net', decimal: true),
            if (!_editing) ...[
              Text(
                'Opening balance',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              _field('Opening quantity', 'quantity', decimal: true),
              _field('Opening net weight (g)', 'openingWeight', decimal: true),
            ],
            _field('Reorder level', 'reorder', decimal: true),
            if (_canViewRates) ...[
              const SizedBox(height: 6),
              Text(
                'Rates and charges',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              _field(
                'Purchase rate (₹)',
                'purchase',
                decimal: true,
                decimalPlaces: 2,
                enabled: _canManageRates,
              ),
              _field(
                'Sale rate (₹)',
                'sale',
                decimal: true,
                decimalPlaces: 2,
                enabled: _canManageRates,
              ),
              _field(
                'Making charge (₹)',
                'making',
                decimal: true,
                decimalPlaces: 2,
                enabled: _canManageRates,
              ),
              _field(
                'Wastage (%)',
                'wastage',
                decimal: true,
                enabled: _canManageRates,
              ),
            ],
            _field('Notes', 'notes', lines: 3),
            const SizedBox(height: 8),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _saving || _loadingCategories ? null : _save,
                icon: _saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(Icons.save_outlined),
                label: Text(
                  _saving
                      ? 'Saving…'
                      : _editing
                      ? 'Save changes'
                      : 'Add inventory item',
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

Widget _formField(
  String label,
  TextEditingController controller, {
  bool decimal = false,
  bool required = false,
  bool signed = false,
  int maxLines = 1,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: TextFormField(
    controller: controller,
    maxLines: maxLines,
    keyboardType: decimal
        ? const TextInputType.numberWithOptions(decimal: true, signed: true)
        : TextInputType.text,
    validator: (value) {
      final input = value?.trim() ?? '';
      if (input.isEmpty) return required ? 'Required.' : null;
      final pattern = signed ? r'^-?\d+(\.\d{1,3})?$' : r'^\d+(\.\d{1,3})?$';
      if (decimal && !RegExp(pattern).hasMatch(input)) {
        return 'Enter a valid number.';
      }
      return null;
    },
    decoration: InputDecoration(labelText: label),
  ),
);
