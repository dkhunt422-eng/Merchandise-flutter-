import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:merchandise/core/platform/business_pdf_documents.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('invoice export creates a valid PDF with silver item details', () async {
    final bytes = await BusinessPdfDocuments.invoice({
      'business_name': 'Raj Silver Industries',
      'business_tax_id': 'GSTIN-TEST',
      'bill_number': 'INV-2026-001',
      'customer_name': 'सुदेश शर्मा',
      'subtotal': '1000.00',
      'discount_amount': '50.00',
      'tax_percent': '3.00',
      'tax_amount': '28.50',
      'total_amount': '978.50',
      'paid_amount': '500.00',
      'balance_due': '478.50',
      'items': [
        {
          'item_name': 'चाँदी की पायल',
          'sku': 'ANK-001',
          'quantity': '2.000',
          'unit': 'pair',
          'gross_weight_g': '40.000',
          'net_weight_g': '38.500',
          'unit_rate': '25.00',
          'making_charge': '35.00',
          'line_total': '1000.00',
        },
      ],
    });

    _expectPdf(bytes);
  });

  test(
    'report export handles nested summaries and multipage records',
    () async {
      final bytes = await BusinessPdfDocuments.report({
        'report_title': 'Inventory Report',
        'from': '2026-11-01',
        'to': '2026-11-27',
        'summary': {
          'stock': {'item_count': 2, 'net_weight_g': '500.000'},
        },
        'rows': [
          for (var index = 0; index < 180; index++)
            {
              'item_code': 'SKU-$index',
              'item_name': 'Silver item $index',
              'gross_weight_g': '10.000',
              'net_weight_g': '9.500',
              'purity': '925',
              'material_type': 'Sterling silver',
              'stock_status': 'In stock',
            },
        ],
      });

      _expectPdf(bytes);
    },
  );
}

void _expectPdf(List<int> bytes) {
  expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
  expect(bytes.length, greaterThan(1000));
  expect(String.fromCharCodes(bytes), contains('%%EOF'));
}
