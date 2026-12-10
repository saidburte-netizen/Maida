import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'app_failure.dart';

String failureMessage(BuildContext context, AppFailure failure) {
  final l10n = context.l10n;
  final message = switch (failure) {
    NetworkFailure() => l10n.networkError,
    TimeoutFailure() => l10n.timeoutError,
    UnauthorizedFailure(code: 'invalid_credentials') =>
      l10n.invalidCredentialsError,
    UnauthorizedFailure(code: 'email_not_confirmed') =>
      l10n.emailNotConfirmedError,
    UnauthorizedFailure() => l10n.unauthorizedError,
    InvalidCredentialsFailure() => l10n.invalidCredentialsError,
    EmailNotConfirmedFailure() => l10n.emailNotConfirmedError,
    CaptchaFailure() => l10n.captchaError,
    ForbiddenFailure(code: 'not_verified') => l10n.notVerifiedError,
    ForbiddenFailure() => l10n.forbiddenError,
    NotVerifiedFailure() => l10n.notVerifiedError,
    ValidationFailure(code: 'captcha_failed') => l10n.captchaError,
    ValidationFailure() => l10n.validationError,
    RateLimitedFailure() => l10n.rateLimitedError,
    ConflictFailure() => l10n.conflictError,
    InsufficientSharesFailure() => l10n.insufficientSharesError,
    InsufficientCashFailure() => l10n.insufficientCashError,
    ApprovalRequiredFailure() => l10n.approvalRequiredError,
    ServerFailure() => l10n.serverError,
    UnknownFailure() => l10n.unknownError,
  };
  if (kDebugMode &&
      failure.debugMessage != null &&
      failure.debugMessage!.isNotEmpty) {
    return '$message\n(${failure.debugMessage})';
  }
  return message;
}
