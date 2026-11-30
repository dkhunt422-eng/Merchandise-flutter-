class FinanceSummary {
  const FinanceSummary({
    required this.receivables,
    required this.payables,
    required this.salesThisMonth,
    required this.purchasesThisMonth,
    required this.customerPaymentsThisMonth,
    required this.supplierPaymentsThisMonth,
    required this.expensesThisMonth,
  });

  final String receivables;
  final String payables;
  final String salesThisMonth;
  final String purchasesThisMonth;
  final String customerPaymentsThisMonth;
  final String supplierPaymentsThisMonth;
  final String expensesThisMonth;

  factory FinanceSummary.fromJson(Map<String, dynamic> json) => FinanceSummary(
    receivables: json['receivables']?.toString() ?? '0.00',
    payables: json['payables']?.toString() ?? '0.00',
    salesThisMonth: json['sales_this_month']?.toString() ?? '0.00',
    purchasesThisMonth: json['purchases_this_month']?.toString() ?? '0.00',
    customerPaymentsThisMonth:
        json['customer_payments_this_month']?.toString() ?? '0.00',
    supplierPaymentsThisMonth:
        json['supplier_payments_this_month']?.toString() ?? '0.00',
    expensesThisMonth: json['expenses_this_month']?.toString() ?? '0.00',
  );
}

class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.date,
    required this.category,
    required this.description,
    required this.amount,
    required this.paymentMethod,
    this.reference,
    this.notes,
  });

  final int id;
  final String date;
  final String category;
  final String description;
  final String amount;
  final String paymentMethod;
  final String? reference;
  final String? notes;

  factory ExpenseRecord.fromJson(Map<String, dynamic> json) => ExpenseRecord(
    id: json['id'] as int,
    date: json['expense_date'] as String? ?? '',
    category: json['category'] as String? ?? '',
    description: json['description'] as String? ?? '',
    amount: json['amount']?.toString() ?? '0.00',
    paymentMethod: json['payment_method'] as String? ?? 'cash',
    reference: json['reference'] as String?,
    notes: json['notes'] as String?,
  );
}

class ExpensePage {
  const ExpensePage({
    required this.records,
    required this.currentPage,
    required this.lastPage,
  });

  final List<ExpenseRecord> records;
  final int currentPage;
  final int lastPage;
}

class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.sourceType,
    required this.direction,
    required this.occurredAt,
    required this.amount,
    required this.paymentMethod,
    required this.description,
    this.reference,
    this.partyName,
    this.category,
  });

  final String id;
  final String sourceType;
  final String direction;
  final DateTime? occurredAt;
  final String amount;
  final String paymentMethod;
  final String description;
  final String? reference;
  final String? partyName;
  final String? category;

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) =>
      FinanceTransaction(
        id: json['id']?.toString() ?? '',
        sourceType: json['source_type'] as String? ?? '',
        direction: json['direction'] as String? ?? 'outflow',
        occurredAt: DateTime.tryParse(json['occurred_at'] as String? ?? ''),
        amount: json['amount']?.toString() ?? '0.00',
        paymentMethod: json['payment_method'] as String? ?? 'other',
        description: json['description'] as String? ?? '',
        reference: json['reference'] as String?,
        partyName: json['party_name'] as String?,
        category: json['category'] as String?,
      );
}

class FinanceTransactionPage {
  const FinanceTransactionPage({
    required this.records,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<FinanceTransaction> records;
  final int currentPage;
  final int lastPage;
  final int total;

  factory FinanceTransactionPage.fromJson(Map<String, dynamic> body) {
    final rows = body['data'] as List<dynamic>? ?? const [];
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return FinanceTransactionPage(
      records: rows
          .map(
            (row) => FinanceTransaction.fromJson(row as Map<String, dynamic>),
          )
          .toList(growable: false),
      currentPage: meta['current_page'] as int? ?? 1,
      lastPage: meta['last_page'] as int? ?? 1,
      total: meta['total'] as int? ?? rows.length,
    );
  }
}
