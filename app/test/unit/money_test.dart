import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/utils/money.dart';

void main() {
  test('formats ETB string', () {
    expect(Money.formatEtb('1234.50'), 'ETB 1234.50');
  });

  test('parses decimal string', () {
    final d = Money.parse('100.00');
    expect(d.toString(), '100');
  });
}
