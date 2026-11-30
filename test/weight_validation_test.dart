import 'package:flutter_test/flutter_test.dart';
import 'package:merchandise/core/utils/weight_validation.dart';

void main() {
  test('net weight cannot exceed an entered gross weight', () {
    expect(netWeightExceedsGross('9.000', '9.001'), isTrue);
    expect(netWeightExceedsGross('9.001', '9.001'), isFalse);
  });

  test('an omitted gross weight remains unknown', () {
    expect(netWeightExceedsGross('', '10.000'), isFalse);
  });
}
