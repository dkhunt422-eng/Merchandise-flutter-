import 'package:flutter_test/flutter_test.dart';
import 'package:merchandise/features/finance/finance_models.dart';

void main() {
  test('finance transaction page parses amounts, source and pagination', () {
    final page = FinanceTransactionPage.fromJson({
      'data': [
        {
          'id': 'customer_payment:17',
          'source_type': 'customer_payment',
          'source_id': 17,
          'direction': 'income',
          'occurred_at': '2026-11-27T08:30:00.000000Z',
          'amount': '125.50',
          'payment_method': 'upi',
          'reference': 'UPI-17',
          'description': 'Advance payment',
          'party_name': 'Anita Jewellers',
          'category': null,
        },
      ],
      'meta': {'current_page': 2, 'last_page': 4, 'per_page': 20, 'total': 71},
    });

    expect(page.currentPage, 2);
    expect(page.lastPage, 4);
    expect(page.total, 71);
    expect(page.records, hasLength(1));
    final transaction = page.records.single;
    expect(transaction.id, 'customer_payment:17');
    expect(transaction.sourceType, 'customer_payment');
    expect(transaction.direction, 'income');
    expect(transaction.amount, '125.50');
    expect(transaction.partyName, 'Anita Jewellers');
    expect(transaction.occurredAt, DateTime.utc(2026, 11, 27, 8, 30));
  });
}
