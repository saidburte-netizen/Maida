import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/utils/validators.dart';

void main() {
  test('valid ethiopian phone', () {
    expect(Validators.phone('+251912345678'), isNull);
    expect(Validators.phone('+251712345678'), isNull);
  });

  test('invalid phone', () {
    expect(Validators.phone('0912345678'), isNotNull);
    expect(Validators.phone('+251812345678'), isNotNull);
  });

  test('required name', () {
    expect(Validators.requiredName('Abebe'), isNull);
    expect(Validators.requiredName(''), isNotNull);
  });

  test('money validation', () {
    expect(Validators.money('100.00'), isNull);
    expect(Validators.money('-1'), isNotNull);
  });
}
