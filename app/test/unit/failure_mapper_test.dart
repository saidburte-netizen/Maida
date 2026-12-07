import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('maps socket exception to network', () {
    final failure = FailureMapper.from(const SocketException('down'));
    expect(failure, isA<NetworkFailure>());
  });

  test('maps timeout', () {
    final failure = FailureMapper.from(TimeoutException('slow'));
    expect(failure, isA<TimeoutFailure>());
  });

  test(
    'maps known authentication failures without treating them as expiry',
    () {
      expect(
        FailureMapper.from(
          const AuthException('wrong password', code: 'invalid_credentials'),
        ),
        isA<InvalidCredentialsFailure>(),
      );
      expect(
        FailureMapper.from(
          const AuthException(
            'confirm your email',
            code: 'email_not_confirmed',
          ),
        ),
        isA<EmailNotConfirmedFailure>(),
      );
      expect(
        FailureMapper.from(
          const AuthException('captcha failed', code: 'captcha_failed'),
        ),
        isA<CaptchaFailure>(),
      );
      expect(
        FailureMapper.from(
          const AuthException('unexpected auth error', code: 'unexpected'),
        ),
        isA<UnknownFailure>(),
      );
    },
  );

  test('maps expired JWT, auth network, and rate-limit failures', () {
    expect(
      FailureMapper.from(
        const AuthException('JWT expired', code: 'token_expired'),
      ),
      isA<UnauthorizedFailure>(),
    );
    expect(
      FailureMapper.from(AuthRetryableFetchException(message: 'offline')),
      isA<NetworkFailure>(),
    );
    expect(
      FailureMapper.from(
        const AuthException(
          'too many requests',
          code: 'over_request_rate_limit',
        ),
      ),
      isA<RateLimitedFailure>(),
    );
  });

  test('maps every contract error prefix', () {
    const cases = <String, Type>{
      'insufficient_remaining_shares': InsufficientSharesFailure,
      'insufficient_cash': InsufficientCashFailure,
      'version_conflict': ConflictFailure,
      'conflict': ConflictFailure,
      'forbidden': ForbiddenFailure,
      'validation_failed': ValidationFailure,
      'approval_required': ApprovalRequiredFailure,
      'not_verified': NotVerifiedFailure,
    };
    for (final entry in cases.entries) {
      final failure = FailureMapper.from(
        PostgrestException(message: '${entry.key}: detail'),
      );
      expect(failure.runtimeType, entry.value, reason: entry.key);
    }
  });

  test('maps postgres permission error', () {
    const error = PostgrestException(message: 'denied', code: '42501');
    expect(FailureMapper.from(error), isA<ForbiddenFailure>());
  });

  test('maps unique violation to conflict', () {
    const error = PostgrestException(message: 'duplicate', code: '23505');
    expect(FailureMapper.from(error), isA<ConflictFailure>());
  });

  test('keeps an existing app failure', () {
    const failure = NotVerifiedFailure();
    expect(FailureMapper.from(failure), same(failure));
  });
}
