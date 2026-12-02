import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('maps socket exception to network', () {
    final f = FailureMapper.from(const SocketException('down'));
    expect(f, isA<NetworkFailure>());
  });

  test('maps insufficient_remaining_shares', () {
    final f = FailureMapper.from(const PostgrestException(message: 'insufficient_remaining_shares: no shares'));
    expect(f, isA<InsufficientSharesFailure>());
  });

  test('maps version_conflict', () {
    final f = FailureMapper.from(const PostgrestException(message: 'version_conflict'));
    expect(f, isA<ConflictFailure>());
  });

  test('maps approval_required', () {
    final f = FailureMapper.from(const PostgrestException(message: 'approval_required: maker-checker'));
    expect(f, isA<ApprovalRequiredFailure>());
  });
}
