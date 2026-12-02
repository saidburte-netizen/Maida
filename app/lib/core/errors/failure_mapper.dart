import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_failure.dart';

class FailureMapper {
  static AppFailure from(Object error) {
    if (error is AppFailure) return error;
    if (error is AuthException) return _fromAuth(error);
    if (error is PostgrestException) return _fromPostgrest(error);
    if (error is SocketException) return const NetworkFailure();
    if (error is TimeoutException) return const TimeoutFailure();
    final msg = error.toString().toLowerCase();
    if (msg.contains('socketexception') || msg.contains('failed host lookup')) {
      return const NetworkFailure();
    }
    if (msg.contains('timeout')) return const TimeoutFailure();
    return const UnknownFailure();
  }

  static AppFailure _fromAuth(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('rate') || msg.contains('too many')) return const RateLimitedFailure();
    if (msg.contains('invalid') || msg.contains('expired') || msg.contains('otp')) {
      return ValidationFailure(e.message, 'validation_failed');
    }
    return UnauthorizedFailure(e.message);
  }

  static AppFailure _fromPostgrest(PostgrestException e) {
    final raw = '${e.message} ${e.details ?? ''} ${e.hint ?? ''}'.toLowerCase();
    String? code;
    for (final c in const [
      'insufficient_remaining_shares',
      'insufficient_cash',
      'version_conflict',
      'forbidden',
      'validation_failed',
      'approval_required',
      'not_verified',
    ]) {
      if (raw.contains(c)) {
        code = c;
        break;
      }
    }
    switch (code) {
      case 'insufficient_remaining_shares':
        return InsufficientSharesFailure(
          'Not enough shares are available for this request.',
          code,
        );
      case 'insufficient_cash':
        return InsufficientCashFailure('Insufficient cash for this operation.', code);
      case 'version_conflict':
        return ConflictFailure(
          'This action conflicts with a recent update. Please refresh and try again.',
          code,
        );
      case 'forbidden':
        return ForbiddenFailure('You do not have permission to perform this action.', code);
      case 'validation_failed':
        return ValidationFailure('Please check the information you entered.', code);
      case 'approval_required':
        return ApprovalRequiredFailure('This action requires approval before it can be applied.', code);
      case 'not_verified':
        return const ForbiddenFailure('Your account must be verified before performing this action.', 'not_verified');
    }
    if (e.code == '42501') return const ForbiddenFailure();
    if (e.code == 'PGRST301' || raw.contains('jwt')) return const UnauthorizedFailure();
    return ServerFailure(e.message);
  }
}
