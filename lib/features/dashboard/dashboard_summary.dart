class DashboardSummary {
  const DashboardSummary({
    required this.inventoryItemCount,
    required this.lowStockItemCount,
    required this.netWeightOnHandG,
    required this.activeProductionJobs,
    required this.completedJobsThisMonth,
    this.activeEmployeeCount,
    this.pendingLeaveCount,
    this.receivables,
    this.payables,
    this.salesThisMonth,
    this.purchasesThisMonth,
    this.unreadNotificationCount,
    this.recentTransactions = const [],
  });

  final int inventoryItemCount;
  final int lowStockItemCount;
  final String netWeightOnHandG;
  final int activeProductionJobs;
  final int completedJobsThisMonth;
  final int? activeEmployeeCount;
  final int? pendingLeaveCount;
  final String? receivables;
  final String? payables;
  final String? salesThisMonth;
  final String? purchasesThisMonth;
  final int? unreadNotificationCount;
  final List<DashboardTransaction> recentTransactions;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final inventory = json['inventory'] as Map<String, dynamic>? ?? const {};
    final production = json['production'] as Map<String, dynamic>? ?? const {};
    final workforce = json['workforce'] as Map<String, dynamic>? ?? const {};
    final leaves = json['leaves'] as Map<String, dynamic>? ?? const {};
    final finance = json['finance'] as Map<String, dynamic>? ?? const {};
    final notifications =
        json['notifications'] as Map<String, dynamic>? ?? const {};
    final transactions =
        json['recent_transactions'] as List<dynamic>? ?? const [];
    return DashboardSummary(
      inventoryItemCount: inventory['items'] as int? ?? 0,
      lowStockItemCount: inventory['low_stock_items'] as int? ?? 0,
      netWeightOnHandG:
          inventory['net_weight_on_hand_g']?.toString() ?? '0.000',
      activeProductionJobs: production['active_jobs'] as int? ?? 0,
      completedJobsThisMonth: production['completed_this_month'] as int? ?? 0,
      activeEmployeeCount: workforce['active_employees'] as int?,
      pendingLeaveCount: leaves['pending_requests'] as int?,
      receivables: finance['receivables']?.toString(),
      payables: finance['payables']?.toString(),
      salesThisMonth: finance['sales_this_month']?.toString(),
      purchasesThisMonth: finance['purchases_this_month']?.toString(),
      unreadNotificationCount: notifications['unread_count'] as int?,
      recentTransactions: transactions
          .map(
            (row) => DashboardTransaction.fromJson(row as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }
}

class DashboardTransaction {
  const DashboardTransaction({
    required this.type,
    this.itemName = '',
    this.quantityDelta,
    this.netWeightDeltaG,
    this.details = '',
    this.amount,
    this.id = '',
    required this.createdAt,
  });

  final String type;
  final String itemName;
  final String? quantityDelta;
  final String? netWeightDeltaG;
  final String details;
  final String? amount;
  final String id;
  final DateTime? createdAt;

  factory DashboardTransaction.fromJson(Map<String, dynamic> json) =>
      DashboardTransaction(
        id: json['id']?.toString() ?? '',
        type: json['source_type'] as String? ?? json['type'] as String? ?? '',
        itemName:
            json['title'] as String? ?? json['item_name'] as String? ?? '',
        details: json['details'] as String? ?? '',
        amount: json['amount']?.toString(),
        quantityDelta: json['quantity_delta']?.toString(),
        netWeightDeltaG: json['net_weight_delta_g']?.toString(),
        createdAt: DateTime.tryParse(
          (json['created_at'] ?? json['occurred_at']) as String? ?? '',
        ),
      );
}
