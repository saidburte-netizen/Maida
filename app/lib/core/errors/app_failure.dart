sealed class AppFailure implements Exception {
  const AppFailure([this.code, this.debugMessage]);

  final String? code;
  final String? debugMessage;

  @override
  String toString() => 'AppFailure($code, $debugMessage)';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure() : super('network');
}

class TimeoutFailure extends AppFailure {
  const TimeoutFailure() : super('timeout');
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure([super.code = 'unauthorized', super.debugMessage]);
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
  const ServerFailure([super.code = 'server', super.debugMessage]);
}

class UnknownFailure extends AppFailure {
  const UnknownFailure([super.code = 'unknown', super.debugMessage]);
}
