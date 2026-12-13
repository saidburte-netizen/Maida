class Validators {
  static final _phone = RegExp(r'^\+251[79]\d{8}$');
  static final _memberNo = RegExp(r'^MD-\d{6}$');
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? phone(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'required';
    if (!_phone.hasMatch(v)) return 'invalid_phone';
    return null;
  }

  static String? requiredName(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'required';
    if (v.length < 2) return 'invalid_name';
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null;
    if (!_email.hasMatch(v)) return 'invalid_email';
    return null;
  }

  static String? requiredEmail(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'required';
    if (!_email.hasMatch(v)) return 'invalid_email';
    return null;
  }

  static String? positiveInt(String? value) {
    final n = int.tryParse((value ?? '').trim());
    if (n == null || n <= 0) return 'positive_number';
    return null;
  }

  static String? money(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'required';
    final n = num.tryParse(v);
    if (n == null || n < 0) return 'invalid_amount';
    return null;
  }

  static String? optionalMemberNo(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null;
    if (!_memberNo.hasMatch(v)) return 'invalid_member_no';
    return null;
  }

  static String? required(String? value) {
    if ((value ?? '').trim().isEmpty) return 'required';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'required';
    if (v.length < 8) return 'weak_password';
    return null;
  }
}
