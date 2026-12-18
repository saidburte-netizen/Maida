import 'dart:typed_data';

import 'kyc_registration_draft.dart';
import 'kyc_submission_status.dart';

abstract class RegistrationRepository {
  Future<SavedKycDraft?> fetchLatestKycDraft();

  Future<KycSubmissionStatus?> fetchLatestKycStatus();

  Future<MyKycStatus> fetchMyKycStatus();

  Future<String> saveKycDraft({required KycRegistrationDraft draft});

  Future<void> uploadKycDocument({
    required String userId,
    required String submissionId,
    required KycDocumentType documentType,
    required String documentId,
    required Uint8List bytes,
    Map<String, dynamic>? livenessMetadata,
  });

  Future<void> submitKycRegistration({
    required String submissionId,
    required String idempotencyKey,
    required String consentVersion,
  });

  Future<void> resubmitRegistration({
    required String submissionId,
    required String idempotencyKey,
  });
}

class SavedKycDraft {
  const SavedKycDraft({
    required this.submissionId,
    required this.draft,
    required this.uploadedDocuments,
  });

  final String submissionId;
  final KycRegistrationDraft draft;
  final Set<KycDocumentType> uploadedDocuments;
}
