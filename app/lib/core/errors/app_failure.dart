sealed class AppFailure implements Exception {
  const AppFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AppFailure($code): $message';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure([super.message = 'No internet connection. Please check your network.']);
}

class TimeoutFailure extends AppFailure {
  const TimeoutFailure([super.message = 'The request took too long. Please try again.']);
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure([super.message = 'Your session has expired. Please log in again.']);
}

class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure([super.message = 'You do not have permission to perform this action.', String? code]) : super(code: code);
}

class ValidationFailure extends AppFailure {
  const ValidationFailure([super.message = 'Please check the information you entered.', String? code]) : super(code: code);
}

class RateLimitedFailure extends AppFailure {
  const RateLimitedFailure([super.message = 'Too many attempts. Please wait and try again.']);
}

class ConflictFailure extends AppFailure {
  const ConflictFailure([super.message = 'This action conflicts with a recent update. Please refresh and try again.', String? code]) : super(code: code);
}

class InsufficientSharesFailure extends AppFailure {
  const InsufficientSharesFailure([super.message = 'Not enough shares are available for this request.', String? code]) : super(code: code);
}

class InsufficientCashFailure extends AppFailure {
  const InsufficientCashFailure([super.message = 'Insufficient cash for this operation.', String? code]) : super(code: code);
}

class ApprovalRequiredFailure extends AppFailure {
  const ApprovalRequiredFailure([super.message = 'This action requires approval before it can be applied.', String? code]) : super(code: code);
}

class ServerFailure extends AppFailure {
  const ServerFailure([super.message = 'A server error occurred. Please try again later.']);
}

class UnknownFailure extends AppFailure {
  const UnknownFailure([super.message = 'Something went wrong. Please try again.']);
}
