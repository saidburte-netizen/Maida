sealed class AppFailure implements Exception {
  const AppFailure([this.code]);

  final String? code;

  @override
  String toString() => 'AppFailure($code)';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure() : super('network');
}

class TimeoutFailure extends AppFailure {
  const TimeoutFailure() : super('timeout');
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure() : super('unauthorized');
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
  const ForbiddenFailure([super.code = 'forbidden']);
}

class ValidationFailure extends AppFailure {
  const ValidationFailure([super.code = 'validation_failed']);
}

class RateLimitedFailure extends AppFailure {
  const RateLimitedFailure() : super('rate_limited');
}

class ConflictFailure extends AppFailure {
  const ConflictFailure() : super('version_conflict');
}

class InsufficientSharesFailure extends AppFailure {
  const InsufficientSharesFailure() : super('insufficient_remaining_shares');
}

class InsufficientCashFailure extends AppFailure {
  const InsufficientCashFailure() : super('insufficient_cash');
}

class ApprovalRequiredFailure extends AppFailure {
  const ApprovalRequiredFailure() : super('approval_required');
}

class NotVerifiedFailure extends AppFailure {
  const NotVerifiedFailure() : super('not_verified');
}

class ServerFailure extends AppFailure {
  const ServerFailure([super.code = 'server']);
}

class UnknownFailure extends AppFailure {
  const UnknownFailure() : super('unknown');
}
