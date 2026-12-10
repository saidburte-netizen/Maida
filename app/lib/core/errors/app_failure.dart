sealed class AppFailure implements Exception {
  const AppFailure([this.code, this.debugMessage]);

  final String? code;
  final String? debugMessage;

  @override
  String toString() => 'AppFailure($code, $debugMessage)';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure([super.code = 'network', super.debugMessage]);
}

class TimeoutFailure extends AppFailure {
  const TimeoutFailure([super.code = 'timeout', super.debugMessage]);
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure([super.code = 'unauthorized', super.debugMessage]);
}

class InvalidCredentialsFailure extends AppFailure {
  const InvalidCredentialsFailure() : super('invalid_credentials');
}

class EmailNotConfirmedFailure extends AppFailure {
  const EmailNotConfirmedFailure() : super('email_not_confirmed');
}

class CaptchaFailure extends AppFailure {
  const CaptchaFailure() : super('captcha');
}

class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure([super.code = 'forbidden', super.debugMessage]);
}

class ValidationFailure extends AppFailure {
  const ValidationFailure([
    super.code = 'validation_failed',
    super.debugMessage,
  ]);
}

class RateLimitedFailure extends AppFailure {
  const RateLimitedFailure([super.code = 'rate_limited', super.debugMessage]);
}

class ConflictFailure extends AppFailure {
  const ConflictFailure([super.code = 'version_conflict', super.debugMessage]);
}

class InsufficientSharesFailure extends AppFailure {
  const InsufficientSharesFailure([
    super.code = 'insufficient_remaining_shares',
    super.debugMessage,
  ]);
}

class InsufficientCashFailure extends AppFailure {
  const InsufficientCashFailure([
    super.code = 'insufficient_cash',
    super.debugMessage,
  ]);
}

class ApprovalRequiredFailure extends AppFailure {
  const ApprovalRequiredFailure([
    super.code = 'approval_required',
    super.debugMessage,
  ]);
}

class NotVerifiedFailure extends AppFailure {
  const NotVerifiedFailure([super.code = 'not_verified', super.debugMessage]);
}

class ServerFailure extends AppFailure {
  const ServerFailure([super.code = 'server', super.debugMessage]);
}

class UnknownFailure extends AppFailure {
  const UnknownFailure([super.code = 'unknown', super.debugMessage]);
}
