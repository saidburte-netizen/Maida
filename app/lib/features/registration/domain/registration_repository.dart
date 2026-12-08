import 'dart:typed_data';

import 'kyc_registration_draft.dart';

abstract class RegistrationRepository {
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
}
