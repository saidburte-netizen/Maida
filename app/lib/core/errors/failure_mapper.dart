import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_failure.dart';

class FailureMapper {
  static AppFailure from(Object error) {
    if (error is AppFailure) return error;
    if (error is AuthException) return _fromAuth(error);
    if (error is PostgrestException) return _fromPostgrest(error);
    if (error is SocketException)
      return NetworkFailure('network', error.message);
    if (error is TimeoutException)
      return TimeoutFailure('timeout', error.message);
    if (error is FormatException)
      return ValidationFailure('validation_failed', error.message);
    final message = error.toString().toLowerCase();
    if (message.contains('socketexception') ||
        message.contains('failed host lookup') ||
        message.contains('network request failed')) {
      return NetworkFailure('network', error.toString());
    }
    if (message.contains('timeout'))
      return TimeoutFailure('timeout', error.toString());
    if (message.contains('jwt expired') ||
        (message.contains('jwt') && message.contains('expired'))) {
      return UnauthorizedFailure('unauthorized', error.toString());
    }
    return UnknownFailure('unknown', error.toString());
  }

  static AppFailure _fromAuth(AuthException error) {
    final message = error.message.toLowerCase();
    final code = (error.code ?? '').toLowerCase();
    if (kDebugMode) {
      debugPrint(
        '[auth-error] code=$code status=${error.statusCode} message=${error.message}',
      );
    }

    if (message.contains('failed host lookup') ||
        message.contains('socketexception') ||
        message.contains('network request failed')) {
      return const NetworkFailure();
    }
    if (code == 'over_request_rate_limit' ||
        message.contains('rate limit') ||
        message.contains('too many')) {
      return const RateLimitedFailure();
    }
    if (code == 'captcha_failed' || message.contains('captcha')) {
      return ValidationFailure('captcha_failed', error.message);
    }
    if (code == 'invalid_credentials' ||
        message.contains('invalid login credentials')) {
      return UnauthorizedFailure('invalid_credentials', error.message);
    }
    if (code == 'email_not_confirmed' ||
        message.contains('email not confirmed')) {
      return UnauthorizedFailure('email_not_confirmed', error.message);
    }
    if (code == 'otp_expired' ||
        code == 'otp_disabled' ||
        ((message.contains('otp') || message.contains('token')) &&
            (message.contains('expired') || message.contains('invalid')))) {
      return ValidationFailure('invalid_otp', error.message);
    }
    if (message.contains('jwt expired') ||
        message.contains('session expired') ||
        message.contains('refresh_token_not_found')) {
      return const UnauthorizedFailure();
    }
    if (message.contains('jwt') ||
        message.contains('not authenticated') ||
        message.contains('unauthorized')) {
      return const UnauthorizedFailure();
    }
    return ServerFailure('auth_error', error.message);
  }

  static AppFailure _fromPostgrest(PostgrestException error) {
    final raw = '${error.message} ${error.details ?? ''} ${error.hint ?? ''}'
        .toLowerCase();
    final detail = [
      error.message,
      if (error.details != null) error.details.toString(),
      if (error.hint != null) error.hint.toString(),
      if (error.code != null) 'code=${error.code}',
    ].join(' | ');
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
      if (raw.contains(code)) return _forCode(code, detail);
    }
    if (error.code == '42501') return ForbiddenFailure('forbidden', detail);
    if (error.code == 'PGRST301' || raw.contains('jwt')) {
      return UnauthorizedFailure('unauthorized', detail);
    }
    if (error.code == '23505')
      return ConflictFailure('version_conflict', detail);
    return ServerFailure('server', detail);
  }

  static AppFailure _forCode(String code, [String? debug]) {
    return switch (code) {
      'insufficient_remaining_shares' => InsufficientSharesFailure(code, debug),
      'insufficient_cash' => InsufficientCashFailure(code, debug),
      'version_conflict' => ConflictFailure(code, debug),
      'forbidden' => ForbiddenFailure(code, debug),
      'validation_failed' => ValidationFailure(code, debug),
      'approval_required' => ApprovalRequiredFailure(code, debug),
      'not_verified' => NotVerifiedFailure(code, debug),
      _ => UnknownFailure(code, debug),
    };
  }
}
