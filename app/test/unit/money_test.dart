import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/utils/money.dart';

void main() {
  test('formats ETB string with two decimals', () {
    expect(Money.formatEtb('1234.5'), 'ETB 1234.50');
    expect(Money.formatEtb('1234.00'), 'ETB 1234.00');
  });

  test('multiplies without floating point', () {
    final result = Money.multiply(Decimal.parse('12.35'), 3);
    expect(result.toStringAsFixed(2), '37.05');
  });

  test('serializes contract money as two decimals', () {
    expect(Money.toContractString(Decimal.parse('1')), '1.00');
  });
}
