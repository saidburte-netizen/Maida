import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/features/settings/domain/account_deletion_request.dart';

void main() {
  test('parses a deletion request and its timestamps', () {
    final request = AccountDeletionRequest.fromJson({
      'id': 'request-1',
      'member_no': 'MD-000001',
      'status': 'processing',
      'requested_at': '2026-01-02T03:04:05Z',
      'handled_at': '2026-01-03T03:04:05Z',
    });

    expect(request.id, 'request-1');
    expect(request.memberNo, 'MD-000001');
    expect(request.status, AccountDeletionStatus.processing);
    expect(request.requestedAt, DateTime.utc(2026, 1, 2, 3, 4, 5));
    expect(request.handledAt, DateTime.utc(2026, 1, 3, 3, 4, 5));
  });

  test('preserves unknown server statuses as unknown', () {
    final request = AccountDeletionRequest.fromJson({
      'id': 'request-1',
      'status': 'future_status',
    });

    expect(request.status, AccountDeletionStatus.unknown);
  });

  test('rejects request payloads without an ID', () {
    expect(
      () => AccountDeletionRequest.fromJson({'status': 'pending'}),
      throwsFormatException,
    );
  });
}
