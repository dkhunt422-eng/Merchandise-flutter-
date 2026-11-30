import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import 'party.dart';
import 'party_repository.dart';

class PartyDetailsScreen extends StatefulWidget {
  const PartyDetailsScreen({
    super.key,
    required this.kind,
    required this.party,
    required this.onEdit,
  });

  final PartyKind kind;
  final PartyRecord party;
  final Future<bool?> Function() onEdit;

  @override
  State<PartyDetailsScreen> createState() => _PartyDetailsScreenState();
}

class _PartyDetailsScreenState extends State<PartyDetailsScreen> {
  PartyAccount? _account;
  PartyHistoryPage? _history;
  String? _type;
  String? _error;
  bool _loading = true;
  bool _loadingHistory = false;

  bool get _isCustomer => widget.kind == PartyKind.customer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  List<(String, String)> _historyTypes(AuthController auth) => [
    if (_isCustomer && auth.user!.can('sales_orders.view'))
      ('orders', 'Sales orders'),
    if (_isCustomer && auth.user!.can('bills.view')) ('bills', 'Invoices'),
    if (_isCustomer && auth.user!.can('bills.view')) ('payments', 'Payments'),
    if (!_isCustomer && auth.user!.can('purchases.view'))
      ('purchases', 'Purchases'),
    if (!_isCustomer && auth.user!.can('purchases.view'))
      ('payments', 'Payments'),
  ];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final account = await context.read<PartyRepository>().account(
        widget.kind,
        widget.party.id,
      );
      if (!mounted) return;
      setState(() {
        _account = account;
        _loading = false;
      });
      final types = _historyTypes(context.read<AuthController>());
      if (types.isNotEmpty) {
        _type ??= types.first.$1;
        await _loadHistory();
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _loadHistory({int page = 1}) async {
    final type = _type;
    if (type == null) return;
    setState(() {
      _loadingHistory = true;
      _error = null;
    });
    try {
      final history = await context.read<PartyRepository>().history(
        widget.kind,
        widget.party.id,
        type: type,
        page: page,
      );
      if (!mounted) return;
      setState(() {
        _history = history;
        _loadingHistory = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loadingHistory = false;
      });
    }
  }

  Future<void> _edit() async {
    final saved = await widget.onEdit();
    if (saved == true && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final isCustomer = _isCustomer;
    final canEdit = auth.user!.can(
      isCustomer ? 'customers.update' : 'suppliers.update',
    );
    final types = _historyTypes(auth);
    final summary = isCustomer ? _account?.billing : _account?.purchases;

    return Scaffold(
      appBar: AppBar(
        title: Text(isCustomer ? 'Customer details' : 'Supplier details'),
        actions: [
          if (canEdit)
            IconButton(
              tooltip: 'Edit ${isCustomer ? 'customer' : 'supplier'}',
              onPressed: _edit,
              icon: Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _contactCard(),
            const SizedBox(height: 12),
            if (_loading && _account == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _account == null)
              _messageCard(_error!, _load)
            else ...[
              if (summary != null) _accountSummary(summary),
              if (isCustomer && _account?.orders != null) ...[
                const SizedBox(height: 10),
                _simpleMetric(
                  'Sales orders',
                  '${_account!.orders!['order_count'] ?? 0}',
                ),
              ],
              if (types.isEmpty)
                Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Text(
                    'Your account does not have permission to view transaction history.',
                    style: TextStyle(color: appMuted),
                  ),
                )
              else ...[
                const SizedBox(height: 22),
                DropdownButtonFormField<String>(
                  initialValue: _type ?? types.first.$1,
                  decoration: const InputDecoration(
                    labelText: 'Transaction history',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final option in types)
                      DropdownMenuItem(
                        value: option.$1,
                        child: Text(option.$2),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _type = value;
                      _history = null;
                    });
                    _loadHistory();
                  },
                ),
                const SizedBox(height: 12),
                if (_loadingHistory && _history == null)
                  const Padding(
                    padding: EdgeInsets.all(22),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_history?.records.isEmpty == true)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Text('No transactions found.'),
                    ),
                  )
                else
                  for (final row in _history?.records ?? const [])
                    _historyCard(row),
                if (_error != null) _messageCard(_error!, _loadHistory),
                if ((_history?.lastPage ?? 1) > 1) _pagination(),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _contactCard() {
    final party = widget.party;
    final location = [
      party.address,
      party.city,
      party.state,
      party.postalCode,
    ].where((value) => value?.trim().isNotEmpty == true).join(', ');
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              party.name,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            if (party.companyName?.isNotEmpty == true)
              _contactLine(Icons.business_outlined, party.companyName!),
            if (party.phone?.isNotEmpty == true)
              _contactLine(Icons.phone_outlined, party.phone!),
            if (party.email?.isNotEmpty == true)
              _contactLine(Icons.email_outlined, party.email!),
            if (party.taxId?.isNotEmpty == true)
              _contactLine(Icons.receipt_long_outlined, party.taxId!),
            if (location.isNotEmpty)
              _contactLine(Icons.location_on_outlined, location),
            if (party.customerType?.isNotEmpty == true)
              _contactLine(Icons.sell_outlined, party.customerType!),
            if (party.notes?.isNotEmpty == true)
              _contactLine(Icons.notes_outlined, party.notes!),
          ],
        ),
      ),
    );
  }

  Widget _contactLine(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: appMuted),
        const SizedBox(width: 9),
        Expanded(child: Text(text)),
      ],
    ),
  );

  Widget _accountSummary(Map<String, dynamic> values) {
    final title = _isCustomer ? 'Sales account' : 'Purchase account';
    final countKey = _isCustomer ? 'bill_count' : 'purchase_count';
    return Card(
      color: const Color(0xFFF8F9FC),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            _metricRow('Documents', '${values[countKey] ?? 0}'),
            _metricRow(
              _isCustomer ? 'Billed' : 'Purchased',
              'Rs. ${values['total_amount'] ?? '0.00'}',
            ),
            _metricRow(
              _isCustomer ? 'Paid' : 'Paid to supplier',
              'Rs. ${values['paid_amount'] ?? '0.00'}',
            ),
            Divider(height: 18),
            _metricRow(
              'Outstanding balance',
              'Rs. ${values['outstanding_balance'] ?? '0.00'}',
              bold: true,
            ),
            _metricRow(
              _isCustomer ? 'Payment records' : 'Supplier payments',
              '${values['payment_count'] ?? 0} · Rs. ${values['payment_total'] ?? '0.00'}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _simpleMetric(String title, String value) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    child: ListTile(
      title: Text(title),
      trailing: Text(value, style: TextStyle(fontWeight: FontWeight.w700)),
    ),
  );

  Widget _metricRow(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: appMuted)),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: TextStyle(fontWeight: bold ? FontWeight.w700 : null),
        ),
      ],
    ),
  );

  Widget _historyCard(Map<String, dynamic> row) {
    final type = _type;
    final documentKey = switch (type) {
      'orders' => 'order_number',
      'bills' => 'bill_number',
      'purchases' => 'purchase_number',
      _ => _isCustomer ? 'bill_number' : 'purchase_number',
    };
    final dateKey = switch (type) {
      'orders' => 'order_date',
      'bills' => 'billed_at',
      'purchases' => 'purchased_at',
      _ => _isCustomer ? 'received_at' : 'paid_at',
    };
    final isPayment = type == 'payments';
    final amount = isPayment ? row['amount'] : row['total_amount'];
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(
          row[documentKey]?.toString() ?? 'Transaction',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            row[dateKey]?.toString(),
            row['status']?.toString(),
            if (isPayment) row['payment_method']?.toString(),
            if (row['balance_due'] != null) 'Balance Rs. ${row['balance_due']}',
          ].where((value) => value?.isNotEmpty == true).join(' · '),
        ),
        trailing: amount == null
            ? null
            : Text(
                'Rs. $amount',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
      ),
    );
  }

  Widget _messageCard(String text, VoidCallback retry) => Card(
    child: ListTile(
      title: Text(text),
      trailing: IconButton(onPressed: retry, icon: Icon(Icons.refresh)),
    ),
  );

  Widget _pagination() {
    final history = _history!;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: history.currentPage <= 1 || _loadingHistory
              ? null
              : () => _loadHistory(page: history.currentPage - 1),
          icon: Icon(Icons.chevron_left),
        ),
        Text('${history.currentPage} / ${history.lastPage} · ${history.total}'),
        IconButton(
          onPressed: history.currentPage >= history.lastPage || _loadingHistory
              ? null
              : () => _loadHistory(page: history.currentPage + 1),
          icon: Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
