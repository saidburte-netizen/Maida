class Validators {
  static final _phone = RegExp(r'^\+251[79]\d{8}$');
  static final _memberNo = RegExp(r'^MD-\d{6}$');

  static String? phone(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Phone number is required.';
    if (!_phone.hasMatch(v)) return 'Use +251 9XXXXXXXX or +251 7XXXXXXXX.';
    return null;
  }

  static String? requiredName(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Full name is required.';
    if (v.length < 2) return 'Name is too short.';
    return null;
  }

  static String? positiveInt(String? value) {
    final v = (value ?? '').trim();
    final n = int.tryParse(v);
    if (n == null || n <= 0) return 'Enter a positive whole number.';
    return null;
  }

  static String? money(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Amount is required.';
    final n = num.tryParse(v);
    if (n == null || n < 0) return 'Enter a valid amount.';
    return null;
  }

  static String? optionalMemberNo(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null;
    if (!_memberNo.hasMatch(v)) return 'Use format MD-000001.';
    return null;
  }
}
