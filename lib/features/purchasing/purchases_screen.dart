import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/weight_validation.dart';
import '../../features/inventory/inventory_item.dart';
import '../../features/inventory/inventory_repository.dart';
import '../../features/parties/party.dart';
import '../../features/parties/party_repository.dart';
import 'purchase_models.dart';
import 'purchase_repository.dart';

Color get _buyInk => appInk;
Color get _buyMuted => appMuted;
Color get _buyLine => appLine;
const _buyGreen = Color(0xFF00A879);
const _buyRed = Color(0xFFE64755);

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  final _search = TextEditingController();
  Timer? _delay;
  PurchasePage? _page;
  String _paymentStatus = 'all';
  String _orderStatus = 'all';
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _delay?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await context.read<PurchaseRepository>().list(
        query: _search.text,
        status: _paymentStatus,
        orderStatus: _orderStatus,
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

  Future<void> _create() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PurchaseEditorScreen()),
    );
    if (changed == true && mounted) _load();
  }

  Future<void> _createOrder() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const PurchaseEditorScreen(initialOrderStatus: 'draft'),
      ),
    );
    if (changed == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    if (!user.can('purchases.view')) {
      return const Scaffold(
        body: Center(
          child: Text('You do not have permission to view purchases.'),
        ),
      );
    }
    final rows = _page?.purchases ?? const <PurchaseOrderRecord>[];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Purchase Orders & Receipts',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (user.can('purchases.create') && user.can('purchases.receive'))
            IconButton(
              tooltip: 'Create purchase order',
              onPressed: _createOrder,
              icon: Icon(Icons.assignment_outlined),
            ),
        ],
      ),
      floatingActionButton: user.can('purchases.create')
          ? FloatingActionButton.extended(
              onPressed: user.can('purchases.receive') ? _create : _createOrder,
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              icon: Icon(Icons.add_shopping_cart_outlined),
              label: Text(
                user.can('purchases.receive')
                    ? 'Record received goods'
                    : 'Create purchase order',
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => _load(page: _page?.currentPage ?? 1),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            TextField(
              controller: _search,
              onChanged: (_) {
                _delay?.cancel();
                _delay = Timer(
                  const Duration(milliseconds: 350),
                  () => _load(),
                );
              },
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search purchase number or supplier',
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
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _orderStatus,
              decoration: const InputDecoration(
                labelText: 'Order status',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All orders')),
                DropdownMenuItem(value: 'draft', child: Text('Draft')),
                DropdownMenuItem(value: 'ordered', child: Text('Ordered')),
                DropdownMenuItem(value: 'received', child: Text('Received')),
                DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
              ],
              onChanged: (value) {
                setState(() => _orderStatus = value ?? 'all');
                _load();
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _paymentStatus,
              decoration: const InputDecoration(
                labelText: 'Payment status',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All payments')),
                DropdownMenuItem(value: 'received', child: Text('Outstanding')),
                DropdownMenuItem(
                  value: 'partial',
                  child: Text('Partially paid'),
                ),
                DropdownMenuItem(value: 'paid', child: Text('Paid')),
                DropdownMenuItem(value: 'void', child: Text('Voided')),
              ],
              onChanged: (value) {
                setState(() => _paymentStatus = value ?? 'all');
                _load();
              },
            ),
            const SizedBox(height: 18),
            if (_loading && _page == null)
              const Padding(
                padding: EdgeInsets.all(44),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _page == null)
              _statusCard(_error!, onRetry: _load)
            else if (rows.isEmpty)
              _emptyState(
                user.can('purchases.create'),
                user.can('purchases.receive'),
              )
            else ...[
              Text(
                'Orders and receipts (${rows.length})',
                style: TextStyle(fontWeight: FontWeight.w700, color: _buyInk),
              ),
              const SizedBox(height: 10),
              for (final purchase in rows) _purchaseCard(purchase),
              if ((_page?.lastPage ?? 1) > 1) _pagination(),
              if (_error != null) _statusCard(_error!, onRetry: _load),
            ],
            if (_loading && _page != null)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _purchaseCard(PurchaseOrderRecord purchase) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: _buyLine),
    ),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      title: Text(
        purchase.supplierName,
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Text(
          '${purchase.number} · ${purchase.purchasedAt} · ${_human(purchase.orderStatus)} · payment ${_human(purchase.paymentStatus)}',
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${purchase.orderStatus == 'received' ? '₹' : 'Order value ₹'}${purchase.total}',
            style: TextStyle(fontWeight: FontWeight.w800, color: _buyInk),
          ),
          Text(
            purchase.orderStatus == 'received'
                ? 'Payable ₹${purchase.balance}'
                : 'Not payable until receipt',
            style: TextStyle(
              fontSize: 12,
              color: purchase.paymentStatus == 'paid' ? _buyGreen : _buyMuted,
            ),
          ),
        ],
      ),
      onTap: () async {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => PurchaseDetailsScreen(purchaseId: purchase.id),
          ),
        );
        if (mounted) _load(page: _page?.currentPage ?? 1);
      },
    ),
  );

  Widget _emptyState(bool canCreate, bool canReceive) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 42, 20, 86),
    child: Column(
      children: [
        Icon(Icons.add_shopping_cart_outlined, size: 54, color: _buyMuted),
        const SizedBox(height: 14),
        Text(
          _search.text.isEmpty
              ? 'No purchase orders yet'
              : 'No matching orders',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        const SizedBox(height: 7),
        Text(
          'Create a draft order, then place and receive it. Inventory and supplier balances update when goods are received.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _buyMuted),
        ),
        if (canCreate) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: canReceive ? _create : _createOrder,
            icon: Icon(Icons.add),
            label: Text(canReceive ? 'Record received goods' : 'Create order'),
          ),
        ],
      ],
    ),
  );

  Widget _pagination() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        onPressed: _page!.currentPage <= 1
            ? null
            : () => _load(page: _page!.currentPage - 1),
        icon: Icon(Icons.chevron_left),
      ),
      Text('${_page!.currentPage} / ${_page!.lastPage}'),
      IconButton(
        onPressed: _page!.currentPage >= _page!.lastPage
            ? null
            : () => _load(page: _page!.currentPage + 1),
        icon: Icon(Icons.chevron_right),
      ),
    ],
  );

  Widget _statusCard(String message, {required VoidCallback onRetry}) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: _buyRed),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}

class PurchaseEditorScreen extends StatefulWidget {
  const PurchaseEditorScreen({
    super.key,
    this.purchase,
    this.initialOrderStatus = 'received',
  });

  final PurchaseOrderRecord? purchase;
  final String initialOrderStatus;

  @override
  State<PurchaseEditorScreen> createState() => _PurchaseEditorScreenState();
}

class _PurchaseEditorScreenState extends State<PurchaseEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _number;
  late final TextEditingController _purchasedAt;
  late final TextEditingController _dueDate;
  late final TextEditingController _discount;
  late final TextEditingController _tax;
  late final TextEditingController _notes;
  final List<_PurchaseDraftLine> _items = [];
  int? _supplierId;
  String? _selectedSupplierName;
  bool _saving = false;
  String? _error;

  bool get _isDraftOrder =>
      widget.purchase?.orderStatus == 'draft' ||
      (widget.purchase == null && widget.initialOrderStatus == 'draft');

  @override
  void initState() {
    super.initState();
    final purchase = widget.purchase;
    final now = DateTime.now();
    _number = TextEditingController(
      text: purchase?.number ?? 'RSI-PO-${now.microsecondsSinceEpoch}',
    );
    _purchasedAt = TextEditingController(
      text: purchase?.purchasedAt ?? _date(now),
    );
    _dueDate = TextEditingController(text: purchase?.dueDate ?? '');
    _discount = TextEditingController(text: purchase?.discount ?? '0.00');
    _tax = TextEditingController(text: purchase?.taxPercent ?? '0.000');
    _notes = TextEditingController(text: purchase?.notes ?? '');
    _supplierId = purchase?.supplierId;
    _selectedSupplierName = purchase?.supplierName;
    if (purchase != null) {
      _items.addAll(purchase.items.map(_PurchaseDraftLine.fromPurchase));
    }
  }

  @override
  void dispose() {
    _number.dispose();
    _purchasedAt.dispose();
    _dueDate.dispose();
    _discount.dispose();
    _tax.dispose();
    _notes.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.purchase != null
            ? _isDraftOrder
                  ? 'Edit purchase order'
                  : 'Edit purchase'
            : _isDraftOrder
            ? 'Create purchase order'
            : 'Record received goods',
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Form(
          key: _form,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _field(_number, 'Purchase number', required: true),
                  const SizedBox(height: 12),
                  _supplierField(),
                  const SizedBox(height: 12),
                  _field(
                    _purchasedAt,
                    'Purchase date',
                    required: true,
                    date: true,
                  ),
                  const SizedBox(height: 12),
                  _field(_dueDate, 'Due date (optional)', date: true),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _field(_discount, 'Discount (₹)', decimals: 2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _field(_tax, 'Tax percent', decimals: 3)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Items (${_items.length})',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _addLine,
                        icon: Icon(Icons.add),
                        label: const Text('Add item'),
                      ),
                    ],
                  ),
                  if (_items.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        _isDraftOrder
                            ? 'Add planned items. Stock changes only when the supplier order is received.'
                            : 'Add received inventory items to update stock.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _buyMuted),
                      ),
                    )
                  else
                    for (final item in _items) _lineCard(item),
                  const SizedBox(height: 10),
                  Card(
                    color: Color(0xFFF8F9FB),
                    elevation: 0,
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        _isDraftOrder
                            ? 'The server calculates the order total. Inventory changes only when the supplier order is received.'
                            : 'Purchase totals and inventory increases are calculated by the server when saved.',
                        style: TextStyle(color: _buyMuted),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _field(_notes, 'Notes (optional)', maxLines: 3),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: _buyRed)),
                  ],
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.save_outlined),
                    label: Text(
                      _saving
                          ? 'Saving...'
                          : _isDraftOrder
                          ? 'Save draft order'
                          : 'Record goods received',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _supplierField() => Autocomplete<PartyRecord>(
    initialValue: TextEditingValue(text: _selectedSupplierName ?? ''),
    displayStringForOption: (party) => party.name,
    optionsBuilder: (value) async {
      final query = value.text.trim();
      if (query.length < 2) return const <PartyRecord>[];
      try {
        return (await context.read<PartyRepository>().list(
          PartyKind.supplier,
          query: query,
          perPage: 20,
        )).records;
      } on ApiException {
        return const <PartyRecord>[];
      }
    },
    onSelected: (party) {
      _supplierId = party.id;
      _selectedSupplierName = party.name;
    },
    fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          decoration: const InputDecoration(
            labelText: 'Supplier',
            hintText: 'Search supplier',
            border: OutlineInputBorder(),
          ),
          validator: (_) => _supplierId == null
              ? 'Select a supplier from the results.'
              : null,
          onChanged: (value) {
            if (value.trim() != _selectedSupplierName) _supplierId = null;
          },
        ),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    int maxLines = 1,
    int? decimals,
    bool date = false,
  }) => TextFormField(
    controller: controller,
    maxLines: maxLines,
    keyboardType: decimals == null
        ? TextInputType.text
        : const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (required && text.isEmpty) return 'This field is required.';
      if (decimals != null && text.isNotEmpty && !_decimal(text, decimals)) {
        return 'Enter a non-negative number with valid decimal places.';
      }
      if (date && text.isNotEmpty && !_isoDate(text)) {
        return 'Use YYYY-MM-DD.';
      }
      return null;
    },
  );

  Widget _lineCard(_PurchaseDraftLine item) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    margin: const EdgeInsets.only(top: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: _buyLine),
    ),
    child: ListTile(
      title: Text(
        item.item.name,
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${item.quantity.text} ${item.item.unit} · ${item.weight.text} g · ₹${item.rate.text}/g',
      ),
      trailing: IconButton(
        onPressed: () => setState(() {
          _items.remove(item);
          item.dispose();
        }),
        icon: Icon(Icons.delete_outline, color: _buyRed),
      ),
    ),
  );

  Future<void> _addLine() async {
    final line = await showDialog<_PurchaseDraftLine>(
      context: context,
      builder: (_) => _PurchaseLineDialog(isOrder: _isDraftOrder),
    );
    if (line != null && mounted) setState(() => _items.add(line));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_supplierId == null || _items.isEmpty) {
      setState(
        () => _error = _supplierId == null
            ? 'Select a supplier.'
            : 'Add at least one purchase item.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      'purchase_number': _number.text.trim(),
      'supplier_id': _supplierId,
      'purchased_at': _purchasedAt.text.trim(),
      if (_dueDate.text.trim().isNotEmpty) 'due_date': _dueDate.text.trim(),
      'discount_amount': _discount.text.trim().isEmpty
          ? '0.00'
          : _discount.text.trim(),
      'tax_percent': _tax.text.trim().isEmpty ? '0.000' : _tax.text.trim(),
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      if (widget.purchase == null) 'order_status': widget.initialOrderStatus,
      'items': _items.map((item) => item.toPayload()).toList(),
    };
    try {
      await context.read<PurchaseRepository>().save(
        payload,
        id: widget.purchase?.id,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _PurchaseLineDialog extends StatefulWidget {
  const _PurchaseLineDialog({this.isOrder = false});
  final bool isOrder;
  @override
  State<_PurchaseLineDialog> createState() => _PurchaseLineDialogState();
}

class _PurchaseLineDialogState extends State<_PurchaseLineDialog> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController(text: '1.000');
  final _gross = TextEditingController();
  final _weight = TextEditingController(text: '0.000');
  final _rate = TextEditingController(text: '0.00');
  final _making = TextEditingController(text: '0.00');
  InventoryItem? _item;
  String? _selectedText;
  String? _error;

  @override
  void dispose() {
    _quantity.dispose();
    _gross.dispose();
    _weight.dispose();
    _rate.dispose();
    _making.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.isOrder ? 'Add ordered item' : 'Add received item'),
    content: Form(
      key: _form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Autocomplete<InventoryItem>(
              displayStringForOption: (item) => '${item.sku} · ${item.name}',
              optionsBuilder: (value) async {
                final query = value.text.trim();
                if (query.length < 2) return const <InventoryItem>[];
                try {
                  return (await context.read<InventoryRepository>().list(
                    query: query,
                    perPage: 20,
                  )).items;
                } on ApiException {
                  return const <InventoryItem>[];
                }
              },
              onSelected: (item) {
                setState(() {
                  _item = item;
                  _selectedText = '${item.sku} · ${item.name}';
                });
              },
              fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
                  TextFormField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: const InputDecoration(
                      labelText: 'Inventory item',
                      hintText: 'Search SKU or name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (_) =>
                        _item == null ? 'Select an inventory item.' : null,
                    onChanged: (value) {
                      if (value.trim() != _selectedText) {
                        setState(() {
                          _item = null;
                          _selectedText = null;
                        });
                      }
                    },
                  ),
            ),
            const SizedBox(height: 10),
            _numeric(_quantity, 'Quantity', 3),
            const SizedBox(height: 10),
            _numeric(_gross, 'Gross weight (g)', 3, required: false),
            const SizedBox(height: 10),
            _numeric(_weight, 'Net weight (g)', 3),
            const SizedBox(height: 10),
            _numeric(_rate, 'Purchase rate per gram (₹)', 2),
            const SizedBox(height: 10),
            _numeric(_making, 'Making charge per unit (₹)', 2),
            if (_item != null) ...[
              const SizedBox(height: 8),
              Text(
                'Current stock: ${_item!.quantityOnHand} ${_item!.unit} · ${_item!.netWeightOnHandG} g',
                style: TextStyle(color: _buyMuted),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: _buyRed)),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState?.validate() != true || _item == null) return;
          if (_zero(_quantity.text) && _zero(_weight.text)) {
            setState(() => _error = 'Enter a quantity or net weight.');
            return;
          }
          if (netWeightExceedsGross(_gross.text, _weight.text)) {
            setState(() => _error = 'Net weight cannot exceed gross weight.');
            return;
          }
          Navigator.pop(
            context,
            _PurchaseDraftLine(
              item: _item!,
              quantity: _quantity.text,
              gross: _gross.text,
              weight: _weight.text,
              rate: _rate.text,
              making: _making.text,
            ),
          );
        },
        child: const Text('Add item'),
      ),
    ],
  );

  Widget _numeric(
    TextEditingController controller,
    String label,
    int decimals, {
    bool required = true,
  }) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (!required && text.isEmpty) return null;
      return _decimal(text, decimals)
          ? null
          : 'Enter a non-negative value with up to $decimals decimals.';
    },
  );
}

class _PurchaseDraftLine {
  _PurchaseDraftLine({
    required this.item,
    required String quantity,
    required String gross,
    required String weight,
    required String rate,
    required String making,
  }) : quantity = TextEditingController(text: quantity),
       gross = TextEditingController(text: gross),
       weight = TextEditingController(text: weight),
       rate = TextEditingController(text: rate),
       making = TextEditingController(text: making);

  factory _PurchaseDraftLine.fromPurchase(PurchaseLine line) =>
      _PurchaseDraftLine(
        item: InventoryItem(
          id: line.inventoryItemId,
          sku: '',
          name: line.itemName,
          unit: line.unit,
          quantityOnHand: '0',
          netWeightOnHandG: '0',
          reorderLevel: '0',
          isLowStock: false,
        ),
        quantity: line.quantity,
        gross: line.grossWeightG ?? '',
        weight: line.netWeightG,
        rate: line.unitRate,
        making: line.makingCharge,
      );

  final InventoryItem item;
  final TextEditingController quantity, gross, weight, rate, making;
  Map<String, dynamic> toPayload() => {
    'inventory_item_id': item.id,
    'quantity': quantity.text.trim(),
    if (gross.text.trim().isNotEmpty) 'gross_weight_g': gross.text.trim(),
    'net_weight_g': weight.text.trim(),
    'unit_rate': rate.text.trim(),
    'making_charge': making.text.trim(),
  };
  void dispose() {
    quantity.dispose();
    gross.dispose();
    weight.dispose();
    rate.dispose();
    making.dispose();
  }
}

class PurchaseDetailsScreen extends StatefulWidget {
  const PurchaseDetailsScreen({super.key, required this.purchaseId});
  final int purchaseId;
  @override
  State<PurchaseDetailsScreen> createState() => _PurchaseDetailsScreenState();
}

class _PurchaseDetailsScreenState extends State<PurchaseDetailsScreen> {
  PurchaseOrderRecord? _purchase;
  String? _error;
  bool _loading = true, _working = false;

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
      final result = await context.read<PurchaseRepository>().get(
        widget.purchaseId,
      );
      if (mounted) {
        setState(() {
          _purchase = result;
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
    final purchase = _purchase;
    final user = context.watch<AuthController>().user!;
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase details')),
      body: _loading && purchase == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && purchase == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                ],
              ),
            )
          : purchase == null
          ? const SizedBox.shrink()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: Theme.of(context).colorScheme.surface,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  purchase.number,
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              _statusChip(purchase.orderStatus),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            purchase.supplierName,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${purchase.orderStatus == 'received' ? 'Received' : 'Order date'} ${purchase.purchasedAt}',
                            style: TextStyle(color: _buyMuted),
                          ),
                          Text(
                            'Payment: ${_human(purchase.paymentStatus)}',
                            style: TextStyle(color: _buyMuted),
                          ),
                          if (purchase.dueDate != null)
                            Text(
                              'Due ${purchase.dueDate}',
                              style: TextStyle(color: _buyMuted),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    purchase.orderStatus == 'received'
                        ? 'Received items'
                        : 'Ordered items',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  for (final item in purchase.items)
                    Card(
                      color: Theme.of(context).colorScheme.surface,
                      elevation: 0,
                      margin: const EdgeInsets.only(top: 8),
                      child: ListTile(
                        title: Text(
                          item.itemName,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${item.quantity} ${item.unit} · ${item.netWeightG} g × ₹${item.unitRate}/g',
                        ),
                        trailing: Text('₹${item.lineTotal}'),
                      ),
                    ),
                  const SizedBox(height: 14),
                  Card(
                    color: Theme.of(context).colorScheme.surface,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _amount('Subtotal', purchase.subtotal),
                          _amount('Discount', purchase.discount),
                          _amount(
                            'Tax (${purchase.taxPercent}%)',
                            purchase.taxAmount,
                          ),
                          Divider(),
                          _amount('Total', purchase.total, bold: true),
                          _amount('Paid', purchase.paid),
                          _amount(
                            'Payable balance',
                            purchase.balance,
                            bold: true,
                            color: _buyRed,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (purchase.payments.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Supplier payments',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    for (final payment in purchase.payments)
                      Card(
                        color: Theme.of(context).colorScheme.surface,
                        elevation: 0,
                        child: ListTile(
                          leading: Icon(
                            Icons.payments_outlined,
                            color: _buyGreen,
                          ),
                          title: Text(
                            '₹${payment.amount} · ${_human(payment.method)}',
                          ),
                          subtitle: Text(
                            '${payment.paidAt?.toLocal().toString().split('.').first ?? ''}${payment.reference == null ? '' : ' · ${payment.reference}'}',
                          ),
                        ),
                      ),
                  ],
                  if (user.can('purchases.pay') &&
                      purchase.orderStatus == 'received' &&
                      purchase.balance != '0.00' &&
                      purchase.paymentStatus != 'void') ...[
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _working ? null : () => _pay(purchase),
                      icon: Icon(Icons.payments_outlined),
                      label: const Text('Record supplier payment'),
                    ),
                  ],
                  if (purchase.orderStatus == 'draft' &&
                      user.can('purchases.update')) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _working ? null : () => _edit(purchase),
                      icon: Icon(Icons.edit_outlined),
                      label: const Text('Edit draft order'),
                    ),
                    FilledButton.icon(
                      onPressed: _working ? null : () => _placeOrder(purchase),
                      icon: Icon(Icons.send_outlined),
                      label: const Text('Place purchase order'),
                    ),
                    TextButton.icon(
                      onPressed: _working ? null : () => _void(purchase),
                      icon: Icon(Icons.cancel_outlined, color: _buyRed),
                      label: const Text(
                        'Cancel draft order',
                        style: TextStyle(color: _buyRed),
                      ),
                    ),
                  ],
                  if (purchase.orderStatus == 'ordered') ...[
                    if (user.can('purchases.receive'))
                      FilledButton.icon(
                        onPressed: _working ? null : () => _receive(purchase),
                        icon: Icon(Icons.inventory_2_outlined),
                        label: const Text('Receive goods and update stock'),
                      ),
                    if (user.can('purchases.update'))
                      TextButton.icon(
                        onPressed: _working ? null : () => _void(purchase),
                        icon: Icon(Icons.cancel_outlined, color: _buyRed),
                        label: const Text(
                          'Cancel purchase order',
                          style: TextStyle(color: _buyRed),
                        ),
                      ),
                  ],
                  if (purchase.orderStatus == 'received' &&
                      purchase.paymentStatus == 'unpaid' &&
                      user.can('purchases.update')) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _working ? null : () => _edit(purchase),
                      icon: Icon(Icons.edit_outlined),
                      label: const Text('Edit unpaid purchase'),
                    ),
                    TextButton.icon(
                      onPressed: _working ? null : () => _void(purchase),
                      icon: Icon(Icons.cancel_outlined, color: _buyRed),
                      label: const Text(
                        'Void purchase and return goods',
                        style: TextStyle(color: _buyRed),
                      ),
                    ),
                  ],
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(_error!, style: TextStyle(color: _buyRed)),
                    ),
                ],
              ),
            ),
    );
  }

  Future<void> _pay(PurchaseOrderRecord purchase) async {
    final repository = context.read<PurchaseRepository>();
    final form = GlobalKey<FormState>();
    final amount = TextEditingController();
    final reference = TextEditingController();
    var method = 'bank';
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Supplier payment'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Outstanding: ₹${purchase.balance}',
                  style: TextStyle(color: _buyMuted),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _positiveMoney(value ?? '')
                      ? null
                      : 'Enter a positive amount with up to two decimals.',
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(
                    labelText: 'Method',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'bank', child: Text('Bank')),
                    DropdownMenuItem(value: 'upi', child: Text('UPI')),
                    DropdownMenuItem(value: 'cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'card', child: Text('Card')),
                    DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => method = value ?? method),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: reference,
                  decoration: const InputDecoration(
                    labelText: 'Reference (optional)',
                    border: OutlineInputBorder(),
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
                if (form.currentState?.validate() != true) return;
                Navigator.pop(dialogContext, {
                  'amount': amount.text.trim(),
                  'method': method,
                  'reference': reference.text.trim(),
                });
              },
              child: const Text('Record'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    reference.dispose();
    if (result == null || !mounted) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await repository.pay(
        purchase.id,
        amount: result['amount']!,
        method: result['method']!,
        reference: result['reference'],
      );
      await _load();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _edit(PurchaseOrderRecord purchase) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PurchaseEditorScreen(purchase: purchase),
      ),
    );
    if (changed == true && mounted) _load();
  }

  Future<void> _placeOrder(PurchaseOrderRecord purchase) => _confirmTransition(
    purchase: purchase,
    title: 'Place this purchase order?',
    message:
        'The supplier order will be marked as ordered. Inventory will not change until the goods are received.',
    actionLabel: 'Place order',
    action: () => context.read<PurchaseRepository>().placeOrder(purchase.id),
  );

  Future<void> _receive(PurchaseOrderRecord purchase) => _confirmTransition(
    purchase: purchase,
    title: 'Receive these goods?',
    message:
        'This records the full order as received and increases inventory using these purchase items.',
    actionLabel: 'Receive goods',
    action: () => context.read<PurchaseRepository>().receive(purchase.id),
  );

  Future<void> _confirmTransition({
    required PurchaseOrderRecord purchase,
    required String title,
    required String message,
    required String actionLabel,
    required Future<PurchaseOrderRecord> Function() action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await action();
      await _load();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _void(PurchaseOrderRecord purchase) async {
    final repository = context.read<PurchaseRepository>();
    final isReceived = purchase.orderStatus == 'received';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isReceived ? 'Void this purchase?' : 'Cancel this order?'),
        content: Text(
          isReceived
              ? 'This will reduce inventory and retain the purchase and stock history.'
              : 'This will cancel the order. Inventory will not change because the goods have not been received.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(isReceived ? 'Keep purchase' : 'Keep order'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isReceived ? 'Void purchase' : 'Cancel order'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await repository.voidPurchase(purchase.id);
      await _load();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }
}

Widget _amount(String label, String value, {bool bold = false, Color? color}) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: color ?? _buyInk,
                fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ),
          Text(
            '₹$value',
            style: TextStyle(
              color: color ?? _buyInk,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );

Widget _statusChip(String status) {
  final color = switch (status) {
    'received' => _buyGreen,
    'ordered' => const Color(0xFFFF9800),
    'cancelled' => _buyRed,
    _ => const Color(0xFF2864FF),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      _human(status),
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
    ),
  );
}

String _human(String value) => value
    .split('_')
    .map(
      (word) =>
          word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}',
    )
    .join(' ');
String _two(int value) => value.toString().padLeft(2, '0');
String _date(DateTime value) =>
    '${value.year}-${_two(value.month)}-${_two(value.day)}';
bool _isoDate(String value) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value);
bool _decimal(String value, int places) => RegExp(
  r'^\d+(\.\d{1,' + places.toString() + r'})?$',
).hasMatch(value.trim());
bool _positiveMoney(String value) =>
    RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value.trim()) && !_zero(value);
bool _zero(String value) => RegExp(r'^0+(\.0+)?$').hasMatch(value.trim());
