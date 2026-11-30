import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import 'finance_models.dart';
import 'finance_repository.dart';

Color get _finInk => appInk;
Color get _finMuted => appMuted;
Color get _finLine => appLine;
const _finBlue = Color(0xFF2864FF);
const _finGreen = Color(0xFF00A879);
const _finRed = Color(0xFFE64755);

class FinanceOverviewScreen extends StatefulWidget {
  const FinanceOverviewScreen({super.key});

  @override
  State<FinanceOverviewScreen> createState() => _FinanceOverviewScreenState();
}

class _FinanceOverviewScreenState extends State<FinanceOverviewScreen> {
  final _search = TextEditingController();
  final _transactionSearch = TextEditingController();
  Timer? _delay;
  Timer? _transactionDelay;
  FinanceSummary? _summary;
  ExpensePage? _expenses;
  FinanceTransactionPage? _transactions;
  String _transactionDirection = 'all';
  DateTime? _transactionFrom;
  DateTime? _transactionTo;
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
    _transactionDelay?.cancel();
    _search.dispose();
    _transactionSearch.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1, int transactionPage = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = context.read<FinanceRepository>();
      final user = context.read<AuthController>().user!;
      final results = await Future.wait([
        repository.summary(),
        user.can('expenses.view')
            ? repository.expenses(query: _search.text, page: page)
            : Future.value(
                const ExpensePage(records: [], currentPage: 1, lastPage: 1),
              ),
        repository.transactions(
          query: _transactionSearch.text,
          direction: _transactionDirection == 'all'
              ? null
              : _transactionDirection,
          from: _transactionFrom == null
              ? null
              : _transactionDateParameter(_transactionFrom!),
          to: _transactionTo == null
              ? null
              : _transactionDateParameter(_transactionTo!),
          page: transactionPage,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as FinanceSummary;
        _expenses = results[1] as ExpensePage;
        _transactions = results[2] as FinanceTransactionPage;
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
    if (!user.can('finance.view')) {
      return const Scaffold(
        body: Center(
          child: Text('You do not have permission to view finance.'),
        ),
      );
    }
    final expenses = _expenses?.records ?? const <ExpenseRecord>[];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Finance & Accounts',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButton: user.can('expenses.manage')
          ? FloatingActionButton.extended(
              onPressed: () => _editExpense(),
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              icon: Icon(Icons.add),
              label: const Text('Add expense'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => _load(
          page: _expenses?.currentPage ?? 1,
          transactionPage: _transactions?.currentPage ?? 1,
        ),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            if (_summary != null) _summaryGrid(_summary!),
            const SizedBox(height: 20),
            _transactionHistory(
              user.can('bills.view') ||
                  user.can('purchases.view') ||
                  user.can('expenses.view'),
            ),
            if (_error != null)
              _errorCard(
                _error!,
                () => _load(
                  page: _expenses?.currentPage ?? 1,
                  transactionPage: _transactions?.currentPage ?? 1,
                ),
              ),
            const SizedBox(height: 20),
            if (!user.can('expenses.view'))
              Text(
                'Expense records are restricted for your role.',
                style: TextStyle(color: _finMuted),
              )
            else ...[
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Expenses',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (user.can('expenses.manage'))
                    TextButton.icon(
                      onPressed: () => _editExpense(),
                      icon: Icon(Icons.add),
                      label: const Text('Add'),
                    ),
                ],
              ),
              TextField(
                controller: _search,
                onChanged: (_) {
                  _delay?.cancel();
                  _delay = Timer(
                    const Duration(milliseconds: 350),
                    () =>
                        _load(transactionPage: _transactions?.currentPage ?? 1),
                  );
                },
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search expenses',
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _search.clear();
                            _load(
                              transactionPage: _transactions?.currentPage ?? 1,
                            );
                          },
                          icon: Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              if (_loading && _summary == null)
                const Padding(
                  padding: EdgeInsets.all(36),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (expenses.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    _search.text.isEmpty
                        ? 'No expenses recorded.'
                        : 'No matching expenses.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _finMuted),
                  ),
                )
              else ...[
                for (final expense in expenses)
                  _expenseCard(expense, user.can('expenses.manage')),
                if ((_expenses?.lastPage ?? 1) > 1) _pagination(),
              ],
            ],
            if (_loading && _summary != null)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _transactionHistory(bool canViewTransactions) {
    if (!canViewTransactions) {
      return Text(
        'Transaction details are restricted for your role.',
        style: TextStyle(color: _finMuted),
      );
    }

    final records = _transactions?.records ?? const <FinanceTransaction>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Transaction history',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _transactionSearch,
          onChanged: (_) {
            _transactionDelay?.cancel();
            _transactionDelay = Timer(
              const Duration(milliseconds: 350),
              () =>
                  _load(page: _expenses?.currentPage ?? 1, transactionPage: 1),
            );
          },
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search payments and expenses',
            suffixIcon: _transactionSearch.text.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _transactionSearch.clear();
                      _load(
                        page: _expenses?.currentPage ?? 1,
                        transactionPage: 1,
                      );
                    },
                    icon: Icon(Icons.close),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _transactionDirection,
          decoration: const InputDecoration(
            labelText: 'Cash flow',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'all', child: Text('All transactions')),
            DropdownMenuItem(value: 'income', child: Text('Income')),
            DropdownMenuItem(value: 'outflow', child: Text('Outflow')),
          ],
          onChanged: (value) {
            if (value == null || value == _transactionDirection) return;
            setState(() => _transactionDirection = value);
            _load(page: _expenses?.currentPage ?? 1, transactionPage: 1);
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pickTransactionDate(isFrom: true),
              icon: Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(
                _transactionFrom == null
                    ? 'From date'
                    : 'From ${_transactionDateParameter(_transactionFrom!)}',
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickTransactionDate(isFrom: false),
              icon: Icon(Icons.event_outlined, size: 18),
              label: Text(
                _transactionTo == null
                    ? 'To date'
                    : 'To ${_transactionDateParameter(_transactionTo!)}',
              ),
            ),
            if (_transactionFrom != null || _transactionTo != null)
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _transactionFrom = null;
                    _transactionTo = null;
                  });
                  _load(page: _expenses?.currentPage ?? 1, transactionPage: 1);
                },
                icon: Icon(Icons.clear, size: 18),
                label: const Text('Clear dates'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (_loading && _transactions == null)
          Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (records.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'No financial transactions found.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _finMuted),
            ),
          )
        else ...[
          for (final transaction in records) _transactionCard(transaction),
          if ((_transactions?.lastPage ?? 1) > 1) _transactionPagination(),
        ],
      ],
    );
  }

  Widget _transactionCard(FinanceTransaction transaction) {
    final isIncome = transaction.direction == 'income';
    final color = isIncome ? _finGreen : _finRed;
    final partyName = transaction.partyName?.trim() ?? '';
    final description = transaction.description.trim();
    final title = partyName.isNotEmpty
        ? partyName
        : description.isNotEmpty
        ? description
        : _human(transaction.sourceType);
    final details = [
      _human(transaction.sourceType),
      if (transaction.category?.isNotEmpty ?? false) transaction.category!,
      if (transaction.occurredAt != null)
        _transactionDate(transaction.occurredAt!),
      _human(transaction.paymentMethod),
      if (transaction.reference?.isNotEmpty ?? false) transaction.reference!,
      if (partyName.isNotEmpty && description.isNotEmpty) description,
    ].join(' · ');

    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: _finLine),
      ),
      child: ListTile(
        leading: Icon(
          isIncome ? Icons.call_received_outlined : Icons.call_made_outlined,
          color: color,
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(details, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Text(
          '${isIncome ? '+' : '-'}₹${transaction.amount}',
          style: TextStyle(fontWeight: FontWeight.w800, color: color),
        ),
      ),
    );
  }

  Future<void> _pickTransactionDate({required bool isFrom}) async {
    final earliest = DateTime(2000);
    final latest = DateTime(2100);
    final firstDate = isFrom ? earliest : (_transactionFrom ?? earliest);
    final lastDate = isFrom ? (_transactionTo ?? latest) : latest;
    final selected = isFrom ? _transactionFrom : _transactionTo;
    final now = DateTime.now();
    final initialDate =
        selected ??
        (now.isBefore(firstDate)
            ? firstDate
            : now.isAfter(lastDate)
            ? lastDate
            : now);
    final value = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (value == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _transactionFrom = value;
      } else {
        _transactionTo = value;
      }
    });
    await _load(page: _expenses?.currentPage ?? 1, transactionPage: 1);
  }

  Widget _transactionPagination() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        onPressed: _transactions!.currentPage <= 1
            ? null
            : () => _load(
                page: _expenses?.currentPage ?? 1,
                transactionPage: _transactions!.currentPage - 1,
              ),
        icon: Icon(Icons.chevron_left),
      ),
      Text('${_transactions!.currentPage} / ${_transactions!.lastPage}'),
      IconButton(
        onPressed: _transactions!.currentPage >= _transactions!.lastPage
            ? null
            : () => _load(
                page: _expenses?.currentPage ?? 1,
                transactionPage: _transactions!.currentPage + 1,
              ),
        icon: Icon(Icons.chevron_right),
      ),
    ],
  );

  Widget _summaryGrid(FinanceSummary summary) => LayoutBuilder(
    builder: (context, constraints) {
      final count = constraints.maxWidth > 650 ? 3 : 2;
      return GridView.count(
        crossAxisCount: count,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: constraints.maxWidth > 650 ? 2.0 : 1.55,
        children: [
          _summaryTile(
            'Receivables',
            summary.receivables,
            Icons.call_received_outlined,
            _finBlue,
          ),
          _summaryTile(
            'Supplier payables',
            summary.payables,
            Icons.call_made_outlined,
            _finRed,
          ),
          _summaryTile(
            'Sales this month',
            summary.salesThisMonth,
            Icons.trending_up,
            _finGreen,
          ),
          _summaryTile(
            'Purchases this month',
            summary.purchasesThisMonth,
            Icons.shopping_bag_outlined,
            _finBlue,
          ),
          _summaryTile(
            'Customer payments',
            summary.customerPaymentsThisMonth,
            Icons.payments_outlined,
            _finGreen,
          ),
          _summaryTile(
            'Supplier payments',
            summary.supplierPaymentsThisMonth,
            Icons.account_balance_outlined,
            _finRed,
          ),
          _summaryTile(
            'Expenses this month',
            summary.expensesThisMonth,
            Icons.receipt_long_outlined,
            const Color(0xFFFF9800),
          ),
        ],
      );
    },
  );

  Widget _summaryTile(String label, String value, IconData icon, Color color) =>
      Card(
        color: Theme.of(context).colorScheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: _finLine),
        ),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color),
              Text(
                '₹$value',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _finInk,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: _finMuted),
              ),
            ],
          ),
        ),
      );

  Widget _expenseCard(ExpenseRecord expense, bool canManage) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: _finLine),
    ),
    child: ListTile(
      title: Text(
        expense.description,
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${expense.category} · ${expense.date} · ${_human(expense.paymentMethod)}${expense.reference == null ? '' : ' · ${expense.reference}'}',
      ),
      trailing: canManage
          ? PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') _editExpense(expense);
                if (value == 'archive') _archiveExpense(expense);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'archive', child: Text('Archive')),
              ],
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '₹${expense.amount}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _finInk,
                    ),
                  ),
                  Icon(Icons.more_vert),
                ],
              ),
            )
          : Text(
              '₹${expense.amount}',
              style: TextStyle(fontWeight: FontWeight.w800, color: _finInk),
            ),
    ),
  );

  Widget _pagination() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        onPressed: _expenses!.currentPage <= 1
            ? null
            : () => _load(
                page: _expenses!.currentPage - 1,
                transactionPage: _transactions?.currentPage ?? 1,
              ),
        icon: Icon(Icons.chevron_left),
      ),
      Text('${_expenses!.currentPage} / ${_expenses!.lastPage}'),
      IconButton(
        onPressed: _expenses!.currentPage >= _expenses!.lastPage
            ? null
            : () => _load(
                page: _expenses!.currentPage + 1,
                transactionPage: _transactions?.currentPage ?? 1,
              ),
        icon: Icon(Icons.chevron_right),
      ),
    ],
  );

  Widget _errorCard(String message, VoidCallback retry) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: _finRed),
          ),
          TextButton(onPressed: retry, child: const Text('Retry')),
        ],
      ),
    ),
  );

  Future<void> _editExpense([ExpenseRecord? expense]) async {
    final repository = context.read<FinanceRepository>();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _ExpenseDialog(expense: expense),
    );
    if (result == null || !mounted) return;
    try {
      await repository.save(result, id: expense?.id);
      await _load(
        page: _expenses?.currentPage ?? 1,
        transactionPage: _transactions?.currentPage ?? 1,
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _archiveExpense(ExpenseRecord expense) async {
    final repository = context.read<FinanceRepository>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive expense?'),
        content: Text(
          'Archive “${expense.description}”? Its audit record is retained.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await repository.archive(expense.id);
      await _load(
        page: _expenses?.currentPage ?? 1,
        transactionPage: _transactions?.currentPage ?? 1,
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }
}

class _ExpenseDialog extends StatefulWidget {
  const _ExpenseDialog({this.expense});
  final ExpenseRecord? expense;
  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _date;
  late final TextEditingController _category;
  late final TextEditingController _description;
  late final TextEditingController _amount;
  late final TextEditingController _reference;
  late final TextEditingController _notes;
  late String _method;

  @override
  void initState() {
    super.initState();
    final expense = widget.expense;
    final now = DateTime.now();
    _date = TextEditingController(
      text: expense?.date ?? '${now.year}-${_two(now.month)}-${_two(now.day)}',
    );
    _category = TextEditingController(text: expense?.category ?? '');
    _description = TextEditingController(text: expense?.description ?? '');
    _amount = TextEditingController(text: expense?.amount ?? '');
    _reference = TextEditingController(text: expense?.reference ?? '');
    _notes = TextEditingController(text: expense?.notes ?? '');
    _method = expense?.paymentMethod ?? 'cash';
  }

  @override
  void dispose() {
    _date.dispose();
    _category.dispose();
    _description.dispose();
    _amount.dispose();
    _reference.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.expense == null ? 'Add expense' : 'Edit expense'),
    content: Form(
      key: _form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field(_date, 'Date', required: true, date: true),
            const SizedBox(height: 10),
            _field(_category, 'Category', required: true),
            const SizedBox(height: 10),
            _field(_description, 'Description', required: true),
            const SizedBox(height: 10),
            _field(_amount, 'Amount (₹)', required: true, money: true),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _method,
              decoration: const InputDecoration(
                labelText: 'Payment method',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'bank', child: Text('Bank')),
                DropdownMenuItem(value: 'upi', child: Text('UPI')),
                DropdownMenuItem(value: 'card', child: Text('Card')),
                DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                DropdownMenuItem(value: 'other', child: Text('Other')),
              ],
              onChanged: (value) => setState(() => _method = value ?? _method),
            ),
            const SizedBox(height: 10),
            _field(_reference, 'Reference (optional)'),
            const SizedBox(height: 10),
            _field(_notes, 'Notes (optional)', maxLines: 3),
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
          if (_form.currentState?.validate() != true) return;
          Navigator.pop(context, {
            'expense_date': _date.text.trim(),
            'category': _category.text.trim(),
            'description': _description.text.trim(),
            'amount': _amount.text.trim(),
            'payment_method': _method,
            'reference': _reference.text.trim(),
            'notes': _notes.text.trim(),
          });
        },
        child: const Text('Save'),
      ),
    ],
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool date = false,
    bool money = false,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    maxLines: maxLines,
    keyboardType: money
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (required && text.isEmpty) return 'This field is required.';
      if (date && text.isNotEmpty && !_isoDate(text)) return 'Use YYYY-MM-DD.';
      if (money && text.isNotEmpty && !_positiveAmount(text)) {
        return 'Enter a positive amount with up to two decimals.';
      }
      return null;
    },
  );
}

String _human(String value) => value
    .split('_')
    .map(
      (word) =>
          word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}',
    )
    .join(' ');
String _transactionDateParameter(DateTime value) =>
    '${value.year}-${_two(value.month)}-${_two(value.day)}';
String _transactionDate(DateTime value) {
  final date = value.toLocal();
  return '${_transactionDateParameter(date)} ${_two(date.hour)}:${_two(date.minute)}';
}

String _two(int value) => value.toString().padLeft(2, '0');
bool _isoDate(String value) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value);
bool _positiveAmount(String value) =>
    RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value.trim()) &&
    !RegExp(r'^0+(\.0+)?$').hasMatch(value.trim());
