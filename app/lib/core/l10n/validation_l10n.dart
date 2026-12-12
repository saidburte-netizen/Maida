import 'package:flutter/widgets.dart';

import 'l10n.dart';

String? validationMessage(BuildContext context, String? code) {
  if (code == null) return null;
  final l10n = context.l10n;
  return switch (code) {
    'required' => l10n.requiredField,
    'invalid_phone' => l10n.invalidPhone,
    'invalid_email' => l10n.invalidEmail,
    'invalid_member_no' => l10n.invalidMemberNo,
    'invalid_name' => l10n.requiredField,
    'positive_number' => l10n.positiveNumber,
    'invalid_amount' => l10n.invalidAmount,
    'weak_password' => 'Password must be at least 8 characters.',
    _ => l10n.validationError,
  };
}
