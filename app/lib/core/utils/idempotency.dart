import 'package:uuid/uuid.dart';

class Idempotency {
  static const _uuid = Uuid();

  static String next() => _uuid.v4();
}
