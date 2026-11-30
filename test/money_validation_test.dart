import 'package:flutter_test/flutter_test.dart';
import 'package:merchandise/core/utils/money_validation.dart';

void main() {
  test('money validation treats zero exactly', () {
    expect(isPositiveMoneyAmount('0'), isFalse);
    expect(isPositiveMoneyAmount('000.00'), isFalse);
    expect(isPositiveMoneyAmount('0.01'), isTrue);
    expect(isPositiveMoneyAmount('001.00'), isTrue);
  });

  test('money validation rejects unsupported precision and formats', () {
    expect(isPositiveMoneyAmount(''), isFalse);
    expect(isPositiveMoneyAmount('-0.01'), isFalse);
    expect(isPositiveMoneyAmount('1.000'), isFalse);
    expect(isPositiveMoneyAmount('1.'), isFalse);
  });
}
