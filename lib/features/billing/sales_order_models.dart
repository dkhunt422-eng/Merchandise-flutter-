import 'billing_models.dart';

class SalesOrder {
  const SalesOrder({
    required this.id,
    required this.number,
    required this.customerId,
    required this.customerName,
    required this.orderDate,
    required this.subtotal,
    required this.total,
    required this.status,
    required this.items,
    this.dueDate,
    this.discount = '0.00',
    this.taxPercent = '0.000',
    this.taxAmount = '0.00',
    this.notes,
    this.invoiceId,
    this.invoiceNumber,
  });

  final int id;
  final String number;
  final int customerId;
  final String customerName;
  final String orderDate;
  final String? dueDate;
  final String subtotal;
  final String discount;
  final String taxPercent;
  final String taxAmount;
  final String total;
  final String status;
  final String? notes;
  final int? invoiceId;
  final String? invoiceNumber;
  final List<BillLine> items;

  factory SalesOrder.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'] as Map<String, dynamic>? ?? const {};
    final invoice = json['invoice'] as Map<String, dynamic>?;
    return SalesOrder(
      id: json['id'] as int,
      number: json['order_number'] as String? ?? '',
      customerId: json['customer_id'] as int,
      customerName: customer['name'] as String? ?? 'Unknown customer',
      orderDate: json['order_date'] as String? ?? '',
      dueDate: json['due_date'] as String?,
      subtotal: json['subtotal']?.toString() ?? '0.00',
      discount: json['discount_amount']?.toString() ?? '0.00',
      taxPercent: json['tax_percent']?.toString() ?? '0.000',
      taxAmount: json['tax_amount']?.toString() ?? '0.00',
      total: json['total_amount']?.toString() ?? '0.00',
      status: json['status'] as String? ?? 'draft',
      notes: json['notes'] as String?,
      invoiceId: json['sales_bill_id'] as int?,
      invoiceNumber: invoice?['bill_number'] as String?,
      items: (json['items'] as List<dynamic>? ?? const [])
          .map((row) => BillLine.fromJson(row as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class SalesOrderPage {
  const SalesOrderPage({
    required this.orders,
    required this.currentPage,
    required this.lastPage,
  });

  final List<SalesOrder> orders;
  final int currentPage;
  final int lastPage;
}
