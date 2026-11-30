import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/auth/auth_user.dart';
import '../../core/network/api_exception.dart';
import 'sales_order_editor_screen.dart';
import 'sales_order_models.dart';
import 'sales_order_repository.dart';

class SalesOrdersScreen extends StatefulWidget {
  const SalesOrdersScreen({super.key});

  @override
  State<SalesOrdersScreen> createState() => _SalesOrdersScreenState();
}

class _SalesOrdersScreenState extends State<SalesOrdersScreen> {
  final _search = TextEditingController();
  Timer? _delay;
  SalesOrderPage? _page;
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
      final result = await context.read<SalesOrderRepository>().list(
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

  Future<void> _edit(SalesOrder? order) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SalesOrderEditorScreen(order: order)),
    );
    if (changed == true && mounted) _load(page: _page?.currentPage ?? 1);
  }

  Future<bool> _confirmDialog(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep order'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _action(SalesOrder order, String action) async {
    final messages = switch (action) {
      'confirm' => (
        'Confirm order?',
        'This makes the order ready for invoicing. Stock will not change.',
      ),
      'cancel' => (
        'Cancel order?',
        'The order will be retained with cancelled status.',
      ),
      _ => (
        'Delete draft?',
        'The draft will be archived and removed from the active list.',
      ),
    };
    if (!await _confirmDialog(messages.$1, messages.$2) || !mounted) return;
    try {
      final repository = context.read<SalesOrderRepository>();
      if (action == 'confirm') {
        await repository.confirm(order.id);
      } else if (action == 'cancel') {
        await repository.cancel(order.id);
      } else {
        await repository.deleteDraft(order.id);
      }
      if (mounted) _load(page: _page?.currentPage ?? 1);
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  Future<void> _makeInvoice(SalesOrder order) async {
    final now = DateTime.now();
    final number = TextEditingController(
      text:
          'RS-INV-${now.year}${_two(now.month)}${_two(now.day)}-${now.microsecondsSinceEpoch}',
    );
    final date = TextEditingController(text: _date(now));
    final orderDueDate = DateTime.tryParse(order.dueDate ?? '');
    final invoiceDay = DateTime(now.year, now.month, now.day);
    final due = TextEditingController(
      text: orderDueDate != null && !orderDueDate.isBefore(invoiceDay)
          ? order.dueDate!
          : '',
    );
    final form = GlobalKey<FormState>();
    final input = await showDialog<({String number, String date, String due})>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Issue invoice'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: number,
                decoration: const InputDecoration(labelText: 'Invoice number'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter an invoice number.'
                    : null,
              ),
              TextFormField(
                controller: date,
                decoration: const InputDecoration(
                  labelText: 'Invoice date (YYYY-MM-DD)',
                ),
                validator: (value) =>
                    !_isoDate(value ?? '') ? 'Use YYYY-MM-DD.' : null,
              ),
              TextFormField(
                controller: due,
                decoration: const InputDecoration(
                  labelText: 'Due date (optional, YYYY-MM-DD)',
                ),
                validator: (value) {
                  final dueDate = value?.trim() ?? '';
                  if (dueDate.isEmpty) return null;
                  if (!_isoDate(dueDate)) return 'Use YYYY-MM-DD.';
                  final dueAt = DateTime.tryParse(dueDate);
                  final billedAt = DateTime.tryParse(date.text.trim());
                  if (dueAt != null &&
                      billedAt != null &&
                      dueAt.isBefore(billedAt)) {
                    return 'Due date must be on or after invoice date.';
                  }
                  return null;
                },
              ),
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Issuing the invoice deducts stock and starts payment tracking.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState?.validate() != true) return;
              Navigator.pop(context, (
                number: number.text.trim(),
                date: date.text.trim(),
                due: due.text.trim(),
              ));
            },
            child: const Text('Issue invoice'),
          ),
        ],
      ),
    );
    number.dispose();
    date.dispose();
    due.dispose();
    if (input == null || !mounted) return;
    try {
      final result = await context.read<SalesOrderRepository>().invoice(
        order.id,
        billNumber: input.number,
        billedAt: input.date,
        dueDate: input.due.isEmpty ? null : input.due,
      );
      if (!mounted) return;
      _message(
        'Invoice ${result.invoiceNumber ?? input.number} issued. Stock was updated.',
      );
      _load(page: _page?.currentPage ?? 1);
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    if (!user.can('sales_orders.view')) {
      return const Scaffold(
        body: Center(
          child: Text('You do not have permission to view sales orders.'),
        ),
      );
    }
    final orders = _page?.orders ?? const <SalesOrder>[];
    final canCreate = user.can('sales_orders.create');
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Sales orders',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => _edit(null),
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              icon: Icon(Icons.add_shopping_cart_outlined),
              label: const Text('New order'),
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
                _delay = Timer(const Duration(milliseconds: 350), _load);
              },
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search order number or customer',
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
                labelText: 'Order status',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All orders')),
                DropdownMenuItem(value: 'draft', child: Text('Draft')),
                DropdownMenuItem(value: 'confirmed', child: Text('Confirmed')),
                DropdownMenuItem(value: 'invoiced', child: Text('Invoiced')),
                DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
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
              _stateCard(_error!, action: _load)
            else if (orders.isEmpty)
              _empty(canCreate)
            else ...[
              Text(
                'Orders (${orders.length})',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              for (final order in orders) _orderCard(order, user),
              if (_error != null) _stateCard(_error!, action: _load),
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

  Widget _orderCard(SalesOrder order, AuthUser user) {
    final actions = <PopupMenuEntry<String>>[];
    if (order.status == 'draft' && user.can('sales_orders.update')) {
      actions.add(
        const PopupMenuItem(value: 'edit', child: Text('Edit draft')),
      );
      actions.add(
        const PopupMenuItem(value: 'delete', child: Text('Delete draft')),
      );
    }
    if (order.status == 'draft' && user.can('sales_orders.confirm')) {
      actions.add(
        const PopupMenuItem(value: 'confirm', child: Text('Confirm order')),
      );
    }
    if (order.status == 'confirmed' && user.can('sales_orders.cancel')) {
      actions.add(
        const PopupMenuItem(value: 'cancel', child: Text('Cancel order')),
      );
    }
    if (order.status == 'confirmed' &&
        user.can('sales_orders.invoice') &&
        user.can('bills.create')) {
      actions.add(
        const PopupMenuItem(value: 'invoice', child: Text('Issue invoice')),
      );
    }
    final color = switch (order.status) {
      'invoiced' => const Color(0xFF008C67),
      'confirmed' => const Color(0xFF2864FF),
      'cancelled' => const Color(0xFFE64755),
      _ => appMuted,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: appLine),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        title: Text(
          order.customerName,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${order.number} · ${order.orderDate}'),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  Chip(
                    label: Text(_human(order.status)),
                    visualDensity: VisualDensity.compact,
                    labelStyle: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (order.invoiceNumber != null)
                    Chip(
                      label: Text('Invoice ${order.invoiceNumber}'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '₹${order.total}',
              style: TextStyle(fontWeight: FontWeight.w800, color: appInk),
            ),
            if (actions.isNotEmpty)
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _edit(order);
                  }
                  if (value == 'confirm' ||
                      value == 'cancel' ||
                      value == 'delete') {
                    _action(order, value);
                  }
                  if (value == 'invoice') {
                    _makeInvoice(order);
                  }
                },
                itemBuilder: (_) => actions,
              ),
          ],
        ),
        onTap: () => _showDetails(order),
      ),
    );
  }

  Future<void> _showDetails(SalesOrder order) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                order.number,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              Text('${order.customerName} · ${_human(order.status)}'),
              Divider(height: 28),
              for (final item in order.items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.itemName),
                  subtitle: Text(
                    '${item.quantity} ${item.unit} · ${item.netWeightG} g',
                  ),
                  trailing: Text('₹${item.lineTotal}'),
                ),
              Divider(),
              Text('Subtotal ₹${order.subtotal}'),
              Text(
                'Discount ₹${order.discount} · Tax ${order.taxPercent}% (₹${order.taxAmount})',
              ),
              Text(
                'Total ₹${order.total}',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              if (order.invoiceNumber != null)
                Text('Invoice: ${order.invoiceNumber}'),
              if (order.notes?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(order.notes!),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _empty(bool canCreate) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 42, 20, 86),
    child: Column(
      children: [
        Icon(Icons.shopping_bag_outlined, size: 52, color: appMuted),
        const SizedBox(height: 14),
        Text(
          _search.text.isEmpty ? 'No sales orders yet' : 'No matching orders',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        const SizedBox(height: 7),
        Text(
          'Create a draft, confirm it when accepted, then issue an invoice when the sale is ready.',
          textAlign: TextAlign.center,
          style: TextStyle(color: appMuted),
        ),
        if (canCreate) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _edit(null),
            icon: Icon(Icons.add),
            label: const Text('Create sales order'),
          ),
        ],
      ],
    ),
  );

  Widget _stateCard(String message, {required VoidCallback action}) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          TextButton(onPressed: action, child: const Text('Try again')),
        ],
      ),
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
}

String _human(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';
String _two(int value) => value.toString().padLeft(2, '0');
String _date(DateTime value) =>
    '${value.year}-${_two(value.month)}-${_two(value.day)}';
bool _isoDate(String value) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value);
