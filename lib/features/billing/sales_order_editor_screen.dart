import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/weight_validation.dart';
import '../inventory/inventory_item.dart';
import '../inventory/inventory_repository.dart';
import '../parties/party.dart';
import 'billing_models.dart';
import 'billing_repository.dart';
import 'sales_order_models.dart';
import 'sales_order_repository.dart';

class SalesOrderEditorScreen extends StatefulWidget {
  const SalesOrderEditorScreen({super.key, this.order});

  final SalesOrder? order;

  @override
  State<SalesOrderEditorScreen> createState() => _SalesOrderEditorScreenState();
}

class _SalesOrderEditorScreenState extends State<SalesOrderEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _number;
  late final TextEditingController _orderDate;
  late final TextEditingController _dueDate;
  late final TextEditingController _discount;
  late final TextEditingController _tax;
  late final TextEditingController _notes;
  final List<_OrderDraftLine> _items = [];
  int? _customerId;
  String? _customerName;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final order = widget.order;
    final now = DateTime.now();
    _number = TextEditingController(
      text:
          order?.number ??
          'RS-ORD-${now.year}${_two(now.month)}${_two(now.day)}-${now.microsecondsSinceEpoch}',
    );
    _orderDate = TextEditingController(text: order?.orderDate ?? _date(now));
    _dueDate = TextEditingController(text: order?.dueDate ?? '');
    _discount = TextEditingController(text: order?.discount ?? '0.00');
    _tax = TextEditingController(text: order?.taxPercent ?? '0.000');
    _notes = TextEditingController(text: order?.notes ?? '');
    _customerId = order?.customerId;
    _customerName = order?.customerName;
    if (order != null) {
      _items.addAll(order.items.map(_OrderDraftLine.fromLine));
    }
  }

  @override
  void dispose() {
    _number.dispose();
    _orderDate.dispose();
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
        widget.order == null ? 'New sales order' : 'Edit sales order',
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Form(
          key: _form,
          child: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                _text(_number, 'Order number', required: true),
                const SizedBox(height: 12),
                _customerField(),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final fields = [
                      _text(
                        _orderDate,
                        'Order date',
                        required: true,
                        date: true,
                      ),
                      _text(_dueDate, 'Due date (optional)', date: true),
                    ];
                    return constraints.maxWidth < 520
                        ? Column(children: fields)
                        : Row(
                            children: [
                              Expanded(child: fields[0]),
                              const SizedBox(width: 12),
                              Expanded(child: fields[1]),
                            ],
                          );
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _text(_discount, 'Discount amount', decimals: 2),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _text(_tax, 'Tax percent', decimals: 3)),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Items (${_items.length})',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _addLine,
                      icon: const Icon(Icons.add),
                      label: const Text('Add item'),
                    ),
                  ],
                ),
                if (_items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 26),
                    child: Text(
                      'Add at least one inventory item to this order.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  for (final item in _items) _lineCard(item),
                const Card(
                  elevation: 0,
                  color: Color(0xFFF8F9FB),
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'Order values are calculated by the server. Orders do not reserve or reduce stock; stock changes when an invoice is issued.',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _text(_notes, 'Notes (optional)', maxLines: 3),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: Color(0xFFE64755)),
                  ),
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
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving order...' : 'Save draft'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _customerField() => Autocomplete<PartyRecord>(
    initialValue: TextEditingValue(text: _customerName ?? ''),
    displayStringForOption: (record) => record.name,
    optionsBuilder: (value) async {
      final query = value.text.trim();
      if (query.length < 2) return const <PartyRecord>[];
      try {
        return (await context.read<BillingRepository>().customers(
          query,
        )).records;
      } on ApiException {
        return const <PartyRecord>[];
      }
    },
    onSelected: (record) {
      _customerId = record.id;
      _customerName = record.name;
    },
    fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          decoration: const InputDecoration(
            labelText: 'Customer',
            hintText: 'Search customer name',
            border: OutlineInputBorder(),
          ),
          validator: (_) => _customerId == null
              ? 'Select a customer from the results.'
              : null,
          onChanged: (value) {
            if (value.trim() != _customerName) _customerId = null;
          },
        ),
  );

  Widget _text(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool date = false,
    int? decimals,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    maxLines: maxLines,
    keyboardType: decimals == null
        ? TextInputType.text
        : const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      hintText: date ? 'YYYY-MM-DD' : null,
      border: const OutlineInputBorder(),
    ),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (required && text.isEmpty) return 'This field is required.';
      if (date && text.isNotEmpty && !_isoDate(text)) return 'Use YYYY-MM-DD.';
      if (decimals != null && text.isNotEmpty && !_decimal(text, decimals)) {
        return 'Enter a non-negative number with up to $decimals decimal places.';
      }
      return null;
    },
  );

  Widget _lineCard(_OrderDraftLine item) => Card(
    margin: const EdgeInsets.only(top: 8),
    elevation: 0,
    color: Theme.of(context).colorScheme.surface,
    child: ListTile(
      title: Text(
        item.item.name,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${item.quantity.text} ${item.item.unit} · ${item.netWeight.text} g · rate ₹${item.unitRate.text}/g',
      ),
      trailing: IconButton(
        tooltip: 'Remove item',
        onPressed: () => setState(() {
          _items.remove(item);
          item.dispose();
        }),
        icon: const Icon(Icons.delete_outline, color: Color(0xFFE64755)),
      ),
    ),
  );

  Future<void> _addLine() async {
    final line = await showDialog<_OrderDraftLine>(
      context: context,
      builder: (_) => const _OrderLineDialog(),
    );
    if (line != null && mounted) setState(() => _items.add(line));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_customerId == null || _items.isEmpty) {
      setState(
        () => _error = _customerId == null
            ? 'Choose a customer from the search results.'
            : 'Add at least one item.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      'order_number': _number.text.trim(),
      'customer_id': _customerId,
      'order_date': _orderDate.text.trim(),
      if (_dueDate.text.trim().isNotEmpty) 'due_date': _dueDate.text.trim(),
      'discount_amount': _discount.text.trim().isEmpty
          ? '0.00'
          : _discount.text.trim(),
      'tax_percent': _tax.text.trim().isEmpty ? '0.000' : _tax.text.trim(),
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      'items': _items.map((line) => line.toPayload()).toList(),
    };
    try {
      await context.read<SalesOrderRepository>().save(
        payload,
        id: widget.order?.id,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _OrderLineDialog extends StatefulWidget {
  const _OrderLineDialog();

  @override
  State<_OrderLineDialog> createState() => _OrderLineDialogState();
}

class _OrderLineDialogState extends State<_OrderLineDialog> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController(text: '1.000');
  final _gross = TextEditingController();
  final _net = TextEditingController(text: '0.000');
  final _rate = TextEditingController(text: '0.00');
  final _making = TextEditingController(text: '0.00');
  InventoryItem? _item;
  String? _selectedText;
  String? _error;

  @override
  void dispose() {
    _quantity.dispose();
    _gross.dispose();
    _net.dispose();
    _rate.dispose();
    _making.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add order item'),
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
              onSelected: (item) => setState(() {
                _item = item;
                _selectedText = '${item.sku} · ${item.name}';
                _rate.text = item.saleRate ?? '0.00';
                _making.text = item.makingCharge ?? '0.00';
                _gross.text = item.grossWeightG ?? '';
                _net.text = item.netWeightG ?? '0.000';
              }),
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
            _numeric(_gross, 'Gross weight (g)', 3, optional: true),
            const SizedBox(height: 10),
            _numeric(_net, 'Net weight (g)', 3),
            const SizedBox(height: 10),
            _numeric(_rate, 'Sale rate per gram (₹)', 2),
            const SizedBox(height: 10),
            _numeric(_making, 'Making charge per unit (₹)', 2),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Color(0xFFE64755)),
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
      FilledButton(
        onPressed: () {
          if (_form.currentState?.validate() != true || _item == null) return;
          if (_isZero(_quantity.text) && _isZero(_net.text)) {
            setState(() => _error = 'Enter a quantity or net weight.');
            return;
          }
          if (netWeightExceedsGross(_gross.text, _net.text)) {
            setState(() => _error = 'Net weight cannot exceed gross weight.');
            return;
          }
          Navigator.pop(
            context,
            _OrderDraftLine(
              item: _item!,
              quantity: _quantity.text.trim(),
              gross: _gross.text.trim(),
              net: _net.text.trim(),
              rate: _rate.text.trim(),
              making: _making.text.trim(),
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
    int places, {
    bool optional = false,
  }) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (optional && text.isEmpty) return null;
      return _decimal(text, places)
          ? null
          : 'Enter a non-negative number with valid decimal places.';
    },
  );
}

class _OrderDraftLine {
  _OrderDraftLine({
    required this.item,
    required String quantity,
    required String gross,
    required String net,
    required String rate,
    required String making,
  }) : quantity = TextEditingController(text: quantity),
       grossWeight = TextEditingController(text: gross),
       netWeight = TextEditingController(text: net),
       unitRate = TextEditingController(text: rate),
       makingCharge = TextEditingController(text: making);

  factory _OrderDraftLine.fromLine(BillLine line) => _OrderDraftLine(
    item: InventoryItem(
      id: line.inventoryItemId,
      sku: line.sku ?? '',
      name: line.itemName,
      unit: line.unit,
      quantityOnHand: '0.000',
      netWeightOnHandG: '0.000',
      reorderLevel: '0.000',
      isLowStock: false,
    ),
    quantity: line.quantity,
    gross: line.grossWeightG ?? '',
    net: line.netWeightG,
    rate: line.unitRate,
    making: line.makingCharge,
  );

  final InventoryItem item;
  final TextEditingController quantity,
      grossWeight,
      netWeight,
      unitRate,
      makingCharge;

  Map<String, dynamic> toPayload() => {
    'inventory_item_id': item.id,
    'quantity': quantity.text.trim(),
    if (grossWeight.text.trim().isNotEmpty)
      'gross_weight_g': grossWeight.text.trim(),
    'net_weight_g': netWeight.text.trim(),
    'unit_rate': unitRate.text.trim(),
    'making_charge': makingCharge.text.trim(),
  };

  void dispose() {
    quantity.dispose();
    grossWeight.dispose();
    netWeight.dispose();
    unitRate.dispose();
    makingCharge.dispose();
  }
}

String _two(int value) => value.toString().padLeft(2, '0');
String _date(DateTime value) =>
    '${value.year}-${_two(value.month)}-${_two(value.day)}';
bool _isoDate(String value) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value);
bool _decimal(String value, int places) => RegExp(
  r'^\d+(\.\d{1,' + places.toString() + r'})?$',
).hasMatch(value.trim());
bool _isZero(String value) => RegExp(r'^0+(\.0+)?$').hasMatch(value.trim());
