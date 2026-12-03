import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/utils/validators.dart';

void main() {
  test('accepts Ethiopian mobile numbers with +251 and 9/7 prefix', () {
    expect(Validators.phone('+251912345678'), isNull);
    expect(Validators.phone('+251712345678'), isNull);
  });

  test('rejects local format and invalid prefixes', () {
    expect(Validators.phone('0912345678'), 'invalid_phone');
    expect(Validators.phone('+251812345678'), 'invalid_phone');
    expect(Validators.phone('+25191234567'), 'invalid_phone');
  });

  test('validates names and optional email', () {
    expect(Validators.requiredName('Abebe'), isNull);
    expect(Validators.requiredName(''), 'required');
    expect(Validators.email(''), isNull);
    expect(Validators.email('not-an-email'), 'invalid_email');
    expect(Validators.email('member@example.com'), isNull);
  });

  test('validates positive share counts and money amounts', () {
    expect(Validators.positiveInt('10'), isNull);
    expect(Validators.positiveInt('0'), 'positive_number');
    expect(Validators.money('100.00'), isNull);
    expect(Validators.money('-1'), 'invalid_amount');
  });

  test('validates referrer member number format', () {
    expect(Validators.optionalMemberNo('MD-000001'), isNull);
    expect(Validators.optionalMemberNo('MD-1'), 'invalid_member_no');
  });
}
