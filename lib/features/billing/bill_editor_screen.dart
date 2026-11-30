import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/weight_validation.dart';
import '../../features/inventory/inventory_item.dart';
import '../../features/inventory/inventory_repository.dart';
import '../../features/parties/party.dart';
import 'billing_models.dart';
import 'billing_repository.dart';

Color get _editorMuted => appMuted;
Color get _editorLine => appLine;
const _editorRed = Color(0xFFE64755);

class BillEditorScreen extends StatefulWidget {
  const BillEditorScreen({super.key, this.bill});

  final SalesBill? bill;

  @override
  State<BillEditorScreen> createState() => _BillEditorScreenState();
}

class _BillEditorScreenState extends State<BillEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _number;
  late final TextEditingController _billedAt;
  late final TextEditingController _dueDate;
  late final TextEditingController _discount;
  late final TextEditingController _taxPercent;
  late final TextEditingController _notes;
  final List<_DraftBillLine> _items = [];
  int? _customerId;
  String? _selectedCustomerName;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final bill = widget.bill;
    final now = DateTime.now();
    _number = TextEditingController(
      text:
          bill?.number ??
          'RSI-${now.year}${_two(now.month)}${_two(now.day)}-${now.microsecondsSinceEpoch}',
    );
    _billedAt = TextEditingController(text: bill?.billedAt ?? _date(now));
    _dueDate = TextEditingController(text: bill?.dueDate ?? '');
    _discount = TextEditingController(text: bill?.discount ?? '0.00');
    _taxPercent = TextEditingController(text: bill?.taxPercent ?? '0.000');
    _notes = TextEditingController(text: bill?.notes ?? '');
    _customerId = bill?.customerId;
    _selectedCustomerName = bill?.customerName;
    if (bill != null) {
      _items.addAll(bill.items.map(_DraftBillLine.fromBill));
    }
  }

  @override
  void dispose() {
    _number.dispose();
    _billedAt.dispose();
    _dueDate.dispose();
    _discount.dispose();
    _taxPercent.dispose();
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
        widget.bill == null ? 'Create sales bill' : 'Edit sales bill',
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
                  _field(_number, 'Invoice number', required: true),
                  const SizedBox(height: 12),
                  _customerField(),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final fields = [
                        _field(
                          _billedAt,
                          'Invoice date',
                          required: true,
                          hint: 'YYYY-MM-DD',
                        ),
                        _field(
                          _dueDate,
                          'Due date (optional)',
                          hint: 'YYYY-MM-DD',
                        ),
                      ];
                      if (constraints.maxWidth < 520) {
                        return Column(children: fields);
                      }
                      return Row(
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
                        child: _field(
                          _discount,
                          'Discount amount (₹)',
                          decimals: 2,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _field(_taxPercent, 'Tax percent', decimals: 3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Line items (${_items.length})',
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
                      padding: EdgeInsets.symmetric(vertical: 26),
                      child: Text(
                        'Add at least one inventory item to issue stock on this invoice.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _editorMuted),
                      ),
                    )
                  else
                    for (final item in _items) _lineCard(item),
                  const SizedBox(height: 10),
                  Card(
                    color: const Color(0xFFF8F9FB),
                    elevation: 0,
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Invoice totals and stock changes are calculated and validated by the server when you save.',
                        style: TextStyle(color: _editorMuted),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _field(
                    _notes,
                    'Notes (optional)',
                    required: false,
                    maxLines: 3,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: _editorRed)),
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
                    label: Text(_saving ? 'Saving invoice...' : 'Save invoice'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _customerField() => Autocomplete<PartyRecord>(
    initialValue: TextEditingValue(text: _selectedCustomerName ?? ''),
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
      _selectedCustomerName = record.name;
    },
    fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
      return TextFormField(
        controller: controller,
        focusNode: focusNode,
        decoration: const InputDecoration(
          labelText: 'Customer',
          hintText: 'Search customer name',
          border: OutlineInputBorder(),
        ),
        validator: (_) =>
            _customerId == null ? 'Select a customer from the results.' : null,
        onChanged: (value) {
          if (value.trim() != _selectedCustomerName) _customerId = null;
        },
      );
    },
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    String? hint,
    int maxLines = 1,
    int? decimals,
  }) => TextFormField(
    controller: controller,
    maxLines: maxLines,
    keyboardType: decimals == null
        ? TextInputType.text
        : const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      border: const OutlineInputBorder(),
    ),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (required && text.isEmpty) return 'This field is required.';
      if (decimals != null && text.isNotEmpty && !_decimal(text, decimals)) {
        return 'Enter a non-negative number with up to $decimals decimal places.';
      }
      if ((label == 'Invoice date' || label.startsWith('Due date')) &&
          text.isNotEmpty &&
          !_isoDate(text)) {
        return 'Use YYYY-MM-DD.';
      }
      return null;
    },
  );

  Widget _lineCard(_DraftBillLine item) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    margin: const EdgeInsets.only(top: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: _editorLine),
    ),
    child: ListTile(
      title: Text(item.name, style: TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        '${item.quantity.text} ${item.unit} · ${item.weight.text} g · rate ₹${item.rate.text}/g',
      ),
      trailing: IconButton(
        tooltip: 'Remove item',
        onPressed: () => setState(() {
          _items.remove(item);
          item.dispose();
        }),
        icon: Icon(Icons.delete_outline, color: _editorRed),
      ),
    ),
  );

  Future<void> _addLine() async {
    final line = await showDialog<_DraftBillLine>(
      context: context,
      builder: (_) => const _BillLineDialog(),
    );
    if (line != null && mounted) setState(() => _items.add(line));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_customerId == null) {
      setState(() => _error = 'Choose a customer from the search results.');
      return;
    }
    if (_items.isEmpty) {
      setState(() => _error = 'Add at least one bill item.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      'bill_number': _number.text.trim(),
      'customer_id': _customerId,
      'billed_at': _billedAt.text.trim(),
      if (_dueDate.text.trim().isNotEmpty) 'due_date': _dueDate.text.trim(),
      'discount_amount': _discount.text.trim().isEmpty
          ? '0.00'
          : _discount.text.trim(),
      'tax_percent': _taxPercent.text.trim().isEmpty
          ? '0.000'
          : _taxPercent.text.trim(),
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      'items': _items.map((item) => item.toPayload()).toList(),
    };
    try {
      await context.read<BillingRepository>().save(
        payload,
        id: widget.bill?.id,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _BillLineDialog extends StatefulWidget {
  const _BillLineDialog();

  @override
  State<_BillLineDialog> createState() => _BillLineDialogState();
}

class _BillLineDialogState extends State<_BillLineDialog> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController(text: '1.000');
  final _grossWeight = TextEditingController();
  final _netWeight = TextEditingController(text: '0.000');
  final _rate = TextEditingController(text: '0.00');
  final _makingCharge = TextEditingController(text: '0.00');
  InventoryItem? _item;
  String? _selectedItemText;
  String? _lineError;

  @override
  void dispose() {
    _quantity.dispose();
    _grossWeight.dispose();
    _netWeight.dispose();
    _rate.dispose();
    _makingCharge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add invoice item'),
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
                  _selectedItemText = '${item.sku} · ${item.name}';
                  _rate.text = item.saleRate ?? '0.00';
                  _makingCharge.text = item.makingCharge ?? '0.00';
                  _grossWeight.text = item.grossWeightG ?? '';
                  _netWeight.text = item.netWeightG ?? '0.000';
                });
              },
              fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
                  TextFormField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: const InputDecoration(
                      labelText: 'Inventory item',
                      hintText: 'Search by SKU or name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (_) =>
                        _item == null ? 'Select an inventory item.' : null,
                    onChanged: (value) {
                      if (value.trim() != _selectedItemText) {
                        setState(() {
                          _item = null;
                          _selectedItemText = null;
                        });
                      }
                    },
                  ),
            ),
            const SizedBox(height: 10),
            _numericField(_quantity, 'Quantity'),
            const SizedBox(height: 10),
            _numericField(_grossWeight, 'Gross weight (g)', optional: true),
            const SizedBox(height: 10),
            _numericField(_netWeight, 'Net weight (g)'),
            const SizedBox(height: 10),
            _numericField(_rate, 'Sale rate per gram (₹)'),
            const SizedBox(height: 10),
            _numericField(_makingCharge, 'Making charge per unit (₹)'),
            if (_item != null) ...[
              const SizedBox(height: 8),
              Text(
                'Available: ${_item!.quantityOnHand} ${_item!.unit} · ${_item!.netWeightOnHandG} g',
                style: TextStyle(color: _editorMuted),
              ),
            ],
            if (_lineError != null) ...[
              const SizedBox(height: 8),
              Text(_lineError!, style: TextStyle(color: _editorRed)),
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
          if (_isZero(_quantity.text) && _isZero(_netWeight.text)) {
            setState(() => _lineError = 'Enter a quantity or net weight.');
            return;
          }
          if (netWeightExceedsGross(_grossWeight.text, _netWeight.text)) {
            setState(
              () => _lineError = 'Net weight cannot exceed gross weight.',
            );
            return;
          }
          Navigator.pop(
            context,
            _DraftBillLine(
              item: _item!,
              quantityText: _quantity.text.trim(),
              grossWeightText: _grossWeight.text.trim(),
              weightText: _netWeight.text.trim(),
              rateText: _rate.text.trim(),
              makingText: _makingCharge.text.trim(),
            ),
          );
        },
        child: const Text('Add item'),
      ),
    ],
  );

  Widget _numericField(
    TextEditingController controller,
    String label, {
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
      return _decimal(
            text,
            label.contains('rate') || label.contains('charge') ? 2 : 3,
          )
          ? null
          : 'Enter a non-negative number with valid decimal places.';
    },
  );
}

class _DraftBillLine {
  _DraftBillLine({
    required this.item,
    required String quantityText,
    required String grossWeightText,
    required String weightText,
    required String rateText,
    required String makingText,
  }) : quantity = TextEditingController(text: quantityText),
       grossWeight = TextEditingController(text: grossWeightText),
       weight = TextEditingController(text: weightText),
       rate = TextEditingController(text: rateText),
       making = TextEditingController(text: makingText);

  factory _DraftBillLine.fromBill(BillLine line) {
    return _DraftBillLine(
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
      quantityText: line.quantity,
      grossWeightText: line.grossWeightG ?? '',
      weightText: line.netWeightG,
      rateText: line.unitRate,
      makingText: line.makingCharge,
    );
  }

  final InventoryItem item;
  final TextEditingController quantity;
  final TextEditingController grossWeight;
  final TextEditingController weight;
  final TextEditingController rate;
  final TextEditingController making;
  String get name => item.name;
  String get unit => item.unit;

  Map<String, dynamic> toPayload() => {
    'inventory_item_id': item.id,
    'quantity': quantity.text.trim(),
    if (grossWeight.text.trim().isNotEmpty)
      'gross_weight_g': grossWeight.text.trim(),
    'net_weight_g': weight.text.trim(),
    'unit_rate': rate.text.trim(),
    'making_charge': making.text.trim(),
  };

  void dispose() {
    quantity.dispose();
    grossWeight.dispose();
    weight.dispose();
    rate.dispose();
    making.dispose();
  }
}

String _two(int value) => value.toString().padLeft(2, '0');
String _date(DateTime value) =>
    '${value.year}-${_two(value.month)}-${_two(value.day)}';
bool _isoDate(String value) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value);
bool _decimal(String value, int places) {
  final pattern = r'^\d+(\.\d{1,' + places.toString() + r'})?$';
  return RegExp(pattern).hasMatch(value.trim());
}

bool _isZero(String value) => RegExp(r'^0+(\.0+)?$').hasMatch(value.trim());
