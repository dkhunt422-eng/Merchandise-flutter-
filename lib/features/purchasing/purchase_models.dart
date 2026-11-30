class PurchaseLine {
  const PurchaseLine({
    required this.inventoryItemId,
    required this.itemName,
    required this.unit,
    required this.quantity,
    required this.grossWeightG,
    required this.netWeightG,
    required this.unitRate,
    required this.makingCharge,
    required this.lineTotal,
  });

  final int inventoryItemId;
  final String itemName;
  final String unit;
  final String quantity;
  final String? grossWeightG;
  final String netWeightG;
  final String unitRate;
  final String makingCharge;
  final String lineTotal;

  factory PurchaseLine.fromJson(Map<String, dynamic> json) => PurchaseLine(
    inventoryItemId: json['inventory_item_id'] as int,
    itemName: json['item_name'] as String? ?? '',
    unit: json['unit'] as String? ?? 'piece',
    quantity: json['quantity']?.toString() ?? '0.000',
    grossWeightG: json['gross_weight_g']?.toString(),
    netWeightG: json['net_weight_g']?.toString() ?? '0.000',
    unitRate: json['unit_rate']?.toString() ?? '0.00',
    makingCharge: json['making_charge']?.toString() ?? '0.00',
    lineTotal: json['line_total']?.toString() ?? '0.00',
  );
}

class SupplierPaymentRecord {
  const SupplierPaymentRecord({
    required this.id,
    required this.amount,
    required this.method,
    required this.paidAt,
    this.reference,
  });

  final int id;
  final String amount;
  final String method;
  final DateTime? paidAt;
  final String? reference;

  factory SupplierPaymentRecord.fromJson(Map<String, dynamic> json) =>
      SupplierPaymentRecord(
        id: json['id'] as int,
        amount: json['amount']?.toString() ?? '0.00',
        method: json['payment_method'] as String? ?? 'bank',
        paidAt: DateTime.tryParse(json['paid_at'] as String? ?? ''),
        reference: json['reference'] as String?,
      );
}

class PurchaseOrderRecord {
  const PurchaseOrderRecord({
    required this.id,
    required this.number,
    required this.supplierId,
    required this.supplierName,
    required this.purchasedAt,
    required this.subtotal,
    required this.discount,
    required this.taxPercent,
    required this.taxAmount,
    required this.total,
    required this.paid,
    required this.balance,
    required this.paymentStatus,
    required this.orderStatus,
    required this.items,
    required this.payments,
    this.dueDate,
    this.notes,
  });

  final int id;
  final String number;
  final int supplierId;
  final String supplierName;
  final String purchasedAt;
  final String? dueDate;
  final String subtotal;
  final String discount;
  final String taxPercent;
  final String taxAmount;
  final String total;
  final String paid;
  final String balance;
  final String paymentStatus;
  final String orderStatus;
  final String? notes;
  final List<PurchaseLine> items;
  final List<SupplierPaymentRecord> payments;

  factory PurchaseOrderRecord.fromJson(Map<String, dynamic> json) {
    final supplier = json['supplier'] as Map<String, dynamic>? ?? const {};
    return PurchaseOrderRecord(
      id: json['id'] as int,
      number: json['purchase_number'] as String? ?? '',
      supplierId: json['supplier_id'] as int,
      supplierName: supplier['name'] as String? ?? 'Unknown supplier',
      purchasedAt: json['purchased_at'] as String? ?? '',
      dueDate: json['due_date'] as String?,
      subtotal: json['subtotal']?.toString() ?? '0.00',
      discount: json['discount_amount']?.toString() ?? '0.00',
      taxPercent: json['tax_percent']?.toString() ?? '0.000',
      taxAmount: json['tax_amount']?.toString() ?? '0.00',
      total: json['total_amount']?.toString() ?? '0.00',
      paid: json['paid_amount']?.toString() ?? '0.00',
      balance: json['balance_due']?.toString() ?? '0.00',
      paymentStatus:
          json['payment_status'] as String? ??
          (json['status'] as String? ?? 'received'),
      orderStatus: json['order_status'] as String? ?? 'received',
      notes: json['notes'] as String?,
      items: (json['items'] as List<dynamic>? ?? const [])
          .map((row) => PurchaseLine.fromJson(row as Map<String, dynamic>))
          .toList(growable: false),
      payments: (json['payments'] as List<dynamic>? ?? const [])
          .map(
            (row) =>
                SupplierPaymentRecord.fromJson(row as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }
}

class PurchasePage {
  const PurchasePage({
    required this.purchases,
    required this.currentPage,
    required this.lastPage,
  });

  final List<PurchaseOrderRecord> purchases;
  final int currentPage;
  final int lastPage;
}
