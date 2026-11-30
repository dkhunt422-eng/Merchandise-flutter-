class BillingCustomer {
  const BillingCustomer({required this.id, required this.name});

  final int id;
  final String name;

  factory BillingCustomer.fromJson(Map<String, dynamic> json) =>
      BillingCustomer(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
      );
}

class BillLine {
  const BillLine({
    required this.id,
    required this.inventoryItemId,
    required this.itemName,
    required this.sku,
    required this.unit,
    required this.quantity,
    required this.grossWeightG,
    required this.netWeightG,
    required this.unitRate,
    required this.makingCharge,
    required this.lineTotal,
  });

  final int id;
  final int inventoryItemId;
  final String itemName;
  final String? sku;
  final String unit;
  final String quantity;
  final String? grossWeightG;
  final String netWeightG;
  final String unitRate;
  final String makingCharge;
  final String lineTotal;

  factory BillLine.fromJson(Map<String, dynamic> json) => BillLine(
    id: json['id'] as int? ?? 0,
    inventoryItemId: json['inventory_item_id'] as int,
    itemName: json['item_name'] as String? ?? '',
    sku: json['sku'] as String?,
    unit: json['unit'] as String? ?? 'piece',
    quantity: json['quantity']?.toString() ?? '0.000',
    grossWeightG: json['gross_weight_g']?.toString(),
    netWeightG: json['net_weight_g']?.toString() ?? '0.000',
    unitRate: json['unit_rate']?.toString() ?? '0.00',
    makingCharge: json['making_charge']?.toString() ?? '0.00',
    lineTotal: json['line_total']?.toString() ?? '0.00',
  );
}

class BillPayment {
  const BillPayment({
    required this.id,
    required this.amount,
    required this.method,
    required this.receivedAt,
    this.reference,
    this.notes,
  });

  final int id;
  final String amount;
  final String method;
  final DateTime? receivedAt;
  final String? reference;
  final String? notes;

  factory BillPayment.fromJson(Map<String, dynamic> json) => BillPayment(
    id: json['id'] as int,
    amount: json['amount']?.toString() ?? '0.00',
    method: json['payment_method'] as String? ?? 'cash',
    receivedAt: DateTime.tryParse(json['received_at'] as String? ?? ''),
    reference: json['reference'] as String?,
    notes: json['notes'] as String?,
  );
}

class SalesBill {
  const SalesBill({
    required this.id,
    required this.number,
    required this.customerId,
    required this.customerName,
    required this.billedAt,
    required this.subtotal,
    required this.discount,
    required this.taxPercent,
    required this.taxAmount,
    required this.total,
    required this.paid,
    required this.balance,
    required this.status,
    required this.items,
    required this.payments,
    this.dueDate,
    this.notes,
  });

  final int id;
  final String number;
  final int customerId;
  final String customerName;
  final String billedAt;
  final String? dueDate;
  final String subtotal;
  final String discount;
  final String taxPercent;
  final String taxAmount;
  final String total;
  final String paid;
  final String balance;
  final String status;
  final String? notes;
  final List<BillLine> items;
  final List<BillPayment> payments;

  factory SalesBill.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'] as Map<String, dynamic>? ?? const {};
    return SalesBill(
      id: json['id'] as int,
      number: json['bill_number'] as String? ?? '',
      customerId: json['customer_id'] as int,
      customerName: customer['name'] as String? ?? 'Unknown customer',
      billedAt: json['billed_at'] as String? ?? '',
      dueDate: json['due_date'] as String?,
      subtotal: json['subtotal']?.toString() ?? '0.00',
      discount: json['discount_amount']?.toString() ?? '0.00',
      taxPercent: json['tax_percent']?.toString() ?? '0.000',
      taxAmount: json['tax_amount']?.toString() ?? '0.00',
      total: json['total_amount']?.toString() ?? '0.00',
      paid: json['paid_amount']?.toString() ?? '0.00',
      balance: json['balance_due']?.toString() ?? '0.00',
      status: json['status'] as String? ?? 'issued',
      notes: json['notes'] as String?,
      items: (json['items'] as List<dynamic>? ?? const [])
          .map((row) => BillLine.fromJson(row as Map<String, dynamic>))
          .toList(growable: false),
      payments: (json['payments'] as List<dynamic>? ?? const [])
          .map((row) => BillPayment.fromJson(row as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class BillPage {
  const BillPage({
    required this.bills,
    required this.currentPage,
    required this.lastPage,
  });

  final List<SalesBill> bills;
  final int currentPage;
  final int lastPage;
}
