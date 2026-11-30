import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import '../../core/platform/file_exporter.dart';
import '../../core/utils/money_validation.dart';
import 'bill_editor_screen.dart';
import 'billing_models.dart';
import 'billing_repository.dart';
import 'invoice_pdf_exporter.dart';
import '../settings/settings_models.dart';
import '../settings/settings_repository.dart';

Color get _billInk => appInk;
Color get _billMuted => appMuted;
Color get _billLine => appLine;
const _billGreen = Color(0xFF00A879);
const _billRed = Color(0xFFE64755);
const _billBlue = Color(0xFF2864FF);

class SalesBillsScreen extends StatefulWidget {
  const SalesBillsScreen({super.key});

  @override
  State<SalesBillsScreen> createState() => _SalesBillsScreenState();
}

class _SalesBillsScreenState extends State<SalesBillsScreen> {
  final _search = TextEditingController();
  Timer? _delay;
  BillPage? _page;
  String _status = 'all';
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
      final result = await context.read<BillingRepository>().list(
        query: _search.text,
        status: _status,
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

  Future<void> _open(SalesBill? bill) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BillEditorScreen(bill: bill)),
    );
    if (changed == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    if (!user.can('bills.view')) {
      return const Scaffold(
        body: Center(child: Text('You do not have permission to view bills.')),
      );
    }
    final bills = _page?.bills ?? const <SalesBill>[];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Sales invoices',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButton: user.can('bills.create')
          ? FloatingActionButton.extended(
              onPressed: () => _open(null),
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              icon: Icon(Icons.receipt_long_outlined),
              label: const Text('New bill'),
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
                hintText: 'Search bill number or customer',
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
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Bill status',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All bills')),
                DropdownMenuItem(value: 'issued', child: Text('Outstanding')),
                DropdownMenuItem(
                  value: 'partial',
                  child: Text('Partially paid'),
                ),
                DropdownMenuItem(value: 'paid', child: Text('Paid')),
                DropdownMenuItem(value: 'void', child: Text('Voided')),
              ],
              onChanged: (value) {
                setState(() => _status = value ?? 'all');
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
              _messageCard(_error!, onRetry: _load)
            else if (bills.isEmpty)
              _emptyState(user.can('bills.create'))
            else ...[
              Text(
                'Invoices (${bills.length})',
                style: TextStyle(fontWeight: FontWeight.w700, color: _billInk),
              ),
              const SizedBox(height: 10),
              for (final bill in bills) _billCard(bill),
              if (_error != null) _messageCard(_error!, onRetry: _load),
              if ((_page?.lastPage ?? 1) > 1) _pagination(),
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

  Widget _billCard(SalesBill bill) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: _billLine),
    ),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      title: Text(
        bill.customerName,
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Text(
          '${bill.number}  ·  ${bill.billedAt}  ·  ${_human(bill.status)}',
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '₹${bill.total}',
            style: TextStyle(fontWeight: FontWeight.w800, color: _billInk),
          ),
          Text(
            'Due ₹${bill.balance}',
            style: TextStyle(
              fontSize: 12,
              color: bill.status == 'paid' ? _billGreen : _billMuted,
            ),
          ),
        ],
      ),
      onTap: () async {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => BillDetailsScreen(billId: bill.id)),
        );
        if (mounted) _load(page: _page?.currentPage ?? 1);
      },
    ),
  );

  Widget _emptyState(bool canCreate) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 42, 20, 86),
    child: Column(
      children: [
        Icon(Icons.receipt_long_outlined, size: 54, color: _billMuted),
        const SizedBox(height: 14),
        Text(
          _search.text.isEmpty ? 'No bills yet' : 'No matching bills',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        const SizedBox(height: 7),
        Text(
          'Create an invoice to record the sale, issue stock, and track payments.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _billMuted),
        ),
        if (canCreate) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _open(null),
            icon: Icon(Icons.add),
            label: const Text('Create bill'),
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

  Widget _messageCard(String message, {required VoidCallback onRetry}) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: _billRed),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}

class BillDetailsScreen extends StatefulWidget {
  const BillDetailsScreen({super.key, required this.billId});

  final int billId;

  @override
  State<BillDetailsScreen> createState() => _BillDetailsScreenState();
}

class _BillDetailsScreenState extends State<BillDetailsScreen> {
  SalesBill? _bill;
  String? _error;
  bool _loading = true;
  bool _working = false;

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
      final bill = await context.read<BillingRepository>().get(widget.billId);
      if (!mounted) return;
      setState(() {
        _bill = bill;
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
    final bill = _bill;
    final user = context.watch<AuthController>().user!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoice details'),
        actions: [
          if (FileExporter.supportsMobileExports)
            IconButton(
              tooltip: 'Export invoice PDF',
              onPressed: bill == null || _working
                  ? null
                  : () => _exportPdf(bill),
              icon: _working
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.picture_as_pdf_outlined),
            ),
        ],
      ),
      body: _loading && bill == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && bill == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                ],
              ),
            )
          : bill == null
          ? const SizedBox.shrink()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _summary(bill),
                  const SizedBox(height: 14),
                  _sectionTitle('Items'),
                  for (final item in bill.items) _lineCard(item),
                  const SizedBox(height: 12),
                  _totals(bill),
                  if (bill.payments.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _sectionTitle('Payments'),
                    for (final payment in bill.payments) _paymentCard(payment),
                  ],
                  if (bill.notes?.isNotEmpty == true) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Notes: ${bill.notes}',
                      style: TextStyle(color: _billMuted),
                    ),
                  ],
                  if (user.can('bills.pay') &&
                      bill.balance != '0.00' &&
                      bill.status != 'void') ...[
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: _working ? null : () => _receivePayment(bill),
                      icon: Icon(Icons.payments_outlined),
                      label: const Text('Record payment'),
                    ),
                  ],
                  if (user.can('bills.update') && bill.status == 'issued') ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _working ? null : () => _editBill(bill),
                      icon: Icon(Icons.edit_outlined),
                      label: const Text('Edit unpaid bill'),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _working ? null : () => _voidBill(bill),
                      icon: Icon(Icons.cancel_outlined, color: _billRed),
                      label: const Text(
                        'Void bill and return stock',
                        style: TextStyle(color: _billRed),
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: TextStyle(color: _billRed)),
                  ],
                ],
              ),
            ),
    );
  }

  Future<void> _exportPdf(SalesBill bill) async {
    setState(() => _working = true);
    try {
      final user = context.read<AuthController>().user!;
      BusinessProfile? business;
      if (user.can('settings.view') || user.can('settings.manage')) {
        try {
          business = await context.read<SettingsRepository>().businessProfile();
        } on ApiException {
          // Invoice export remains available if this user cannot load the
          // optional business profile.
        }
      }
      final location = await InvoicePdfExporter().export(
        bill,
        business: business,
      );
      if (mounted) {
        final message = defaultTargetPlatform == TargetPlatform.iOS
            ? 'Invoice PDF export opened in the share sheet.'
            : 'Invoice PDF saved: $location';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Could not save the PDF.')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Widget _summary(SalesBill bill) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: _billLine),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  bill.number,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
              ),
              _statusChip(bill.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            bill.customerName,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Invoice date: ${bill.billedAt}',
            style: TextStyle(color: _billMuted),
          ),
          if (bill.dueDate != null)
            Text(
              'Due date: ${bill.dueDate}',
              style: TextStyle(color: _billMuted),
            ),
        ],
      ),
    ),
  );

  Widget _lineCard(BillLine item) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      title: Text(item.itemName, style: TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        '${item.quantity} units · ${item.netWeightG} g × ₹${item.unitRate}/g · making ₹${item.makingCharge}/unit',
      ),
      trailing: Text(
        '₹${item.lineTotal}',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
  );

  Widget _totals(SalesBill bill) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _amountRow('Subtotal', bill.subtotal),
          _amountRow('Discount', bill.discount),
          _amountRow('Tax (${bill.taxPercent}%)', bill.taxAmount),
          Divider(height: 22),
          _amountRow('Total', bill.total, bold: true),
          _amountRow('Paid', bill.paid),
          _amountRow('Balance due', bill.balance, bold: true, color: _billRed),
        ],
      ),
    ),
  );

  Widget _paymentCard(BillPayment payment) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    child: ListTile(
      leading: Icon(Icons.payments_outlined, color: _billGreen),
      title: Text('₹${payment.amount} · ${_human(payment.method)}'),
      subtitle: Text(
        '${payment.receivedAt?.toLocal().toString().split('.').first ?? ''}${payment.reference == null ? '' : ' · ${payment.reference}'}',
      ),
    ),
  );

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      title,
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  );

  Widget _amountRow(
    String label,
    String value, {
    bool bold = false,
    Color? color,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: color ?? _billInk,
              fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
        ),
        Text(
          '₹$value',
          style: TextStyle(
            color: color ?? _billInk,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ],
    ),
  );

  Future<void> _receivePayment(SalesBill bill) async {
    final repository = context.read<BillingRepository>();
    final form = GlobalKey<FormState>();
    final amount = TextEditingController();
    final reference = TextEditingController();
    var method = 'cash';
    final payload = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Record customer payment'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Outstanding balance: ₹${bill.balance}',
                  style: TextStyle(color: _billMuted),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amount,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Payment amount',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _money(value ?? '')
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
                    DropdownMenuItem(value: 'cash', child: Text('Cash')),
                    DropdownMenuItem(
                      value: 'bank',
                      child: Text('Bank transfer'),
                    ),
                    DropdownMenuItem(value: 'upi', child: Text('UPI')),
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
    if (payload == null || !mounted) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await repository.pay(
        bill.id,
        amount: payload['amount']!,
        method: payload['method']!,
        reference: payload['reference'],
      );
      await _load();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _editBill(SalesBill bill) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BillEditorScreen(bill: bill)),
    );
    if (changed == true && mounted) _load();
  }

  Future<void> _voidBill(SalesBill bill) async {
    final repository = context.read<BillingRepository>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Void this bill?'),
        content: const Text(
          'The invoice will be retained in history and its stock will be returned.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep bill'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Void bill'),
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
      await repository.voidBill(bill.id);
      await _load();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }
}

Widget _statusChip(String status) {
  final color = switch (status) {
    'paid' => _billGreen,
    'void' => _billRed,
    'partial' => const Color(0xFFFF9800),
    _ => _billBlue,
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
bool _money(String value) => isPositiveMoneyAmount(value);
