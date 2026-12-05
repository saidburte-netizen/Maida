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
    if (error is FormatException) return const ValidationFailure();
    final message = error.toString().toLowerCase();
    if (message.contains('socketexception') ||
        message.contains('failed host lookup')) {
      return const NetworkFailure();
    }
    if (message.contains('timeout')) return const TimeoutFailure();
    if (message.contains('jwt') || message.contains('not authenticated')) {
      return const UnauthorizedFailure();
    }
    return const UnknownFailure();
  }

  static AppFailure _fromAuth(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('rate') || message.contains('too many')) {
      return const RateLimitedFailure();
    }
    if (message.contains('otp') && (message.contains('expired') || message.contains('invalid'))) {
      return ValidationFailure('validation_failed', error.message);
    }
    if (message.contains('invalid login credentials') ||
        message.contains('email not confirmed') ||
        message.contains('user not found') ||
        message.contains('invalid') ||
        message.contains('password')) {
      return UnauthorizedFailure('unauthorized', error.message);
    }
    return UnauthorizedFailure('unauthorized', error.message);
  }

  static AppFailure _fromPostgrest(PostgrestException error) {
    final raw = '${error.message} ${error.details ?? ''} ${error.hint ?? ''}'
        .toLowerCase();
    const codes = <String>[
      'insufficient_remaining_shares',
      'insufficient_cash',
      'version_conflict',
      'forbidden',
      'validation_failed',
      'approval_required',
      'not_verified',
    ];
    for (final code in codes) {
      if (raw.contains(code)) return _forCode(code);
    }
    if (error.code == '42501') return const ForbiddenFailure();
    if (error.code == 'PGRST301' || raw.contains('jwt')) {
      return const UnauthorizedFailure();
    }
    if (error.code == '23505') return const ConflictFailure();
    return const ServerFailure();
  }

  static AppFailure _forCode(String code) {
    return switch (code) {
      'insufficient_remaining_shares' => const InsufficientSharesFailure(),
      'insufficient_cash' => const InsufficientCashFailure(),
      'version_conflict' => const ConflictFailure(),
      'forbidden' => const ForbiddenFailure(),
      'validation_failed' => const ValidationFailure(),
      'approval_required' => const ApprovalRequiredFailure(),
      'not_verified' => const NotVerifiedFailure(),
      _ => const UnknownFailure(),
    };
  }
}
