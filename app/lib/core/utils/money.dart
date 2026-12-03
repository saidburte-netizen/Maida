import 'package:decimal/decimal.dart';

class Money {
  static Decimal parse(String value) => Decimal.parse(value);

  static String formatEtb(String value) {
    final amount = parse(value);
    return 'ETB ${amount.toStringAsFixed(2)}';
  }

  static String formatDecimalEtb(Decimal value) =>
      'ETB ${value.toStringAsFixed(2)}';

  static String toContractString(Decimal value) => value.toStringAsFixed(2);

  static Decimal multiply(Decimal left, int right) =>
      left * Decimal.fromInt(right);
}
