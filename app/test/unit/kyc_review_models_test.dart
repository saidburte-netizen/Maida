import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';

void main() {
  test('parses review queue metadata and signed document details', () {
    final item = KycReviewItem.fromJson({
      'id': 'submission-1',
      'member_id': 'member-1',
      'member_no': 'MD-000001',
      'full_name': 'Test Member',
      'version': 2,
      'status': 'in_review',
      'age_hours': 7,
      'submitted_at': '2026-12-08T10:00:00Z',
    });
    final detail = KycReviewDetail.fromJson({
      'submission': {'status': 'in_review'},
      'member': {'full_name': 'Test Member', 'member_no': 'MD-000001'},
      'documents': [
        {
          'id': 'document-1',
          'doc_type': 'id_front',
          'status': 'pending',
          'signed_url': 'https://example.test/short-lived',
        },
      ],
    });

    expect(item.version, 2);
    expect(item.ageHours, 7);
    expect(detail.memberName, 'Test Member');
    expect(detail.documents.single.type, 'id_front');
    expect(
      detail.documents.single.signedUrl,
      'https://example.test/short-lived',
    );
  });
}
