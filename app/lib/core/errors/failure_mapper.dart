import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_failure.dart';

class FailureMapper {
  static AppFailure from(Object error) {
    if (error is AppFailure) return error;
    if (error is FunctionException) return _fromFunction(error);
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

  static AppFailure _fromFunction(FunctionException error) {
    dynamic details = error.details;
    if (details is Map) {
      final body = details['error'];
      if (body is Map) {
        final code = body['code']?.toString();
        final message = body['message']?.toString();
        switch (code) {
          case 'validation_failed':
            return ValidationFailure('validation_failed', message);
          case 'conflict':
            return ConflictFailure('conflict', message);
          case 'forbidden':
            return ForbiddenFailure('forbidden', message);
          case 'unauthorized':
            return const UnauthorizedFailure();
          case 'market_closed':
            return MarketClosedFailure('market_closed', message);
          case 'second_confirmation_required':
            return SecondConfirmationFailure(
              'second_confirmation_required',
              message,
            );
          case 'rate_limited':
            return RateLimitedFailure('rate_limited', message);
          case 'insufficient_shares':
            return InsufficientHeldSharesFailure(
              'insufficient_shares',
              message,
            );
          case 'not_found':
            return ValidationFailure('not_found', message);
          case 'internal_error':
          case 'configuration_error':
            return ServerFailure(code ?? 'server', message);
        }
      }
    }
    if (error.status == 401 || error.status == 403) {
      return const ForbiddenFailure();
    }
    if (error.status == 400 || error.status == 409 || error.status == 422) {
      return const ValidationFailure();
    }
    if (error.status == 429) return const RateLimitedFailure();
    return const ServerFailure();
  }

  static AppFailure _fromAuth(AuthException error) {
    if (kDebugMode && error.code != null) {
      debugPrint('Supabase auth error code: ${error.code}');
    }

    if (error is AuthRetryableFetchException) return const NetworkFailure();

    final code = error.code?.toLowerCase();
    final message = error.message.toLowerCase();
    if (code == 'invalid_credentials') {
      return const InvalidCredentialsFailure();
    }
    if (code == 'over_request_rate_limit' ||
        code == 'over_email_send_rate_limit' ||
        code == 'over_sms_send_rate_limit' ||
        message.contains('rate limit') ||
        message.contains('too many')) {
      return const RateLimitedFailure();
    }
    if (code == 'session_expired' ||
        code == 'token_expired' ||
        message.contains('jwt expired') ||
        message.contains('token expired')) {
      return const UnauthorizedFailure();
    }
    if (code == 'weak_password' ||
        code == 'validation_failed' ||
        message.contains('otp') ||
        message.contains('invalid')) {
      return const ValidationFailure();
    }
    return const UnknownFailure();
  }

  static AppFailure _fromPostgrest(PostgrestException error) {
    final raw = '${error.message} ${error.details ?? ''} ${error.hint ?? ''}'
        .toLowerCase();
    const codes = <String>[
      'insufficient_remaining_shares',
      'insufficient_cash',
      'version_conflict',
      'conflict',
      'forbidden',
      'validation_failed',
      'approval_required',
      'not_verified',
      'market_closed',
      'second_confirmation_required',
      'rate_limited',
      'insufficient_shares',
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
      'conflict' => const ConflictFailure(),
      'forbidden' => const ForbiddenFailure(),
      'validation_failed' => const ValidationFailure(),
      'approval_required' => const ApprovalRequiredFailure(),
      'not_verified' => const NotVerifiedFailure(),
      'market_closed' => const MarketClosedFailure(),
      'second_confirmation_required' => const SecondConfirmationFailure(),
      'rate_limited' => const RateLimitedFailure(),
      'insufficient_shares' => const InsufficientHeldSharesFailure(),
      _ => const UnknownFailure(),
    };
  }
}
