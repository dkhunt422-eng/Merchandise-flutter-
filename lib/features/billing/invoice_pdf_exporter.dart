import '../../core/platform/file_exporter.dart';
import '../settings/settings_models.dart';
import 'billing_models.dart';

class InvoicePdfExporter {
  InvoicePdfExporter([FileExporter exporter = const FileExporter()])
    : _exporter = exporter;

  final FileExporter _exporter;

  Future<String> export(SalesBill bill, {BusinessProfile? business}) =>
      _exporter.saveInvoicePdf({
        'business_name': business?.businessName ?? 'Raj Silver Industries',
        'legal_name': business?.legalName,
        'business_email': business?.email,
        'business_phone': business?.phone,
        'business_tax_id': business?.taxId,
        'business_address': business?.address,
        'business_city': business?.city,
        'business_state': business?.state,
        'business_postal_code': business?.postalCode,
        'business_country': business?.country,
        'bill_number': bill.number,
        'customer_name': bill.customerName,
        'billed_at': bill.billedAt,
        'due_date': bill.dueDate,
        'subtotal': bill.subtotal,
        'discount_amount': bill.discount,
        'tax_percent': bill.taxPercent,
        'tax_amount': bill.taxAmount,
        'total_amount': bill.total,
        'paid_amount': bill.paid,
        'balance_due': bill.balance,
        'notes': bill.notes,
        'items': bill.items.map(_line).toList(growable: false),
      });

  Map<String, dynamic> _line(BillLine item) => {
    'item_name': item.itemName,
    'sku': item.sku,
    'quantity': item.quantity,
    'unit': item.unit,
    'gross_weight_g': item.grossWeightG,
    'net_weight_g': item.netWeightG,
    'unit_rate': item.unitRate,
    'making_charge': item.makingCharge,
    'line_total': item.lineTotal,
  };
}
