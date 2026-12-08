import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/features/registration/domain/kyc_submission_status.dart';

void main() {
  test('parses review status and uses the latest status per document type', () {
    final status = KycSubmissionStatus.fromJson({
      'id': 'submission-1',
      'status': 'needs_changes',
      'submitted_at': '2026-12-01T10:00:00Z',
      'decided_at': '2026-12-02T10:00:00Z',
      'decision_reason': 'Please replace the ID front.',
      'kyc_documents': [
        {
          'doc_type': 'id_front',
          'status': 'rejected',
          'reject_reason': 'Image is blurry.',
          'created_at': '2026-12-01T09:00:00Z',
        },
        {
          'doc_type': 'id_front',
          'status': 'pending',
          'reject_reason': null,
          'created_at': '2026-12-03T09:00:00Z',
        },
        {
          'doc_type': 'id_back',
          'status': 'approved',
          'reject_reason': null,
          'created_at': '2026-12-01T09:30:00Z',
        },
      ],
    });

    expect(status.status, 'needs_changes');
    expect(status.decisionReason, 'Please replace the ID front.');
    expect(status.latestDocuments, hasLength(2));
    expect(
      status.latestDocuments
          .singleWhere((document) => document.type == 'id_front')
          .status,
      'pending',
    );
    expect(
      status.latestDocuments
          .singleWhere((document) => document.type == 'id_back')
          .status,
      'approved',
    );
  });
}
