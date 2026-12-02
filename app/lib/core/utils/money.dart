import 'package:decimal/decimal.dart';

class Money {
  static Decimal parse(String value) => Decimal.parse(value);

  static String formatEtb(String value) {
    final d = parse(value);
    return 'ETB ${d.toStringAsFixed(2)}';
  }

  static String toContractString(Decimal value) => value.toStringAsFixed(2);
}
