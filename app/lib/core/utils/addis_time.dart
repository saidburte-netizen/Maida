import 'package:intl/intl.dart';

class AddisTime {
  static const Duration _offset = Duration(hours: 3);

  static DateTime fromUtc(DateTime value) => value.toUtc().add(_offset);

  static String format(DateTime value) {
    return DateFormat('dd MMM yyyy, HH:mm').format(fromUtc(value));
  }

  static String formatShort(DateTime value) {
    return DateFormat('dd MMM, HH:mm').format(fromUtc(value));
  }
}
