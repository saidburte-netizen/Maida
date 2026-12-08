import 'dart:typed_data';

import 'package:maida_sacco/features/registration/domain/kyc_registration_draft.dart';
import 'package:maida_sacco/features/registration/domain/registration_repository.dart';
import 'package:maida_sacco/features/registration/domain/kyc_submission_status.dart';

class FakeRegistrationRepository implements RegistrationRepository {
  SavedKycDraft? savedKycDraft;
  KycSubmissionStatus? kycStatus;
  KycRegistrationDraft? lastKycDraft;
  String? lastSubmissionId;
  String? lastIdempotencyKey;
  String? lastConsentVersion;
  final uploadedKycDocuments = <KycDocumentType>[];
  final uploadedKycDocumentIds = <KycDocumentType, String>{};
  Object? kycError;

  @override
  Future<SavedKycDraft?> fetchLatestKycDraft() async {
    if (kycError != null) throw kycError!;
    return savedKycDraft;
  }

  @override
  Future<KycSubmissionStatus?> fetchLatestKycStatus() async {
    if (kycError != null) throw kycError!;
    return kycStatus;
  }

  @override
  Future<String> saveKycDraft({required KycRegistrationDraft draft}) async {
    if (kycError != null) throw kycError!;
    lastKycDraft = draft;
    return lastSubmissionId ??= 'fake-submission';
  }

  @override
  Future<void> uploadKycDocument({
    required String userId,
    required String submissionId,
    required KycDocumentType documentType,
    required String documentId,
    required Uint8List bytes,
    Map<String, dynamic>? livenessMetadata,
  }) async {
    if (kycError != null) throw kycError!;
    lastSubmissionId = submissionId;
    uploadedKycDocuments.add(documentType);
    uploadedKycDocumentIds[documentType] = documentId;
  }

  @override
  Future<void> submitKycRegistration({
    required String submissionId,
    required String idempotencyKey,
    required String consentVersion,
  }) async {
    if (kycError != null) throw kycError!;
    lastSubmissionId = submissionId;
    lastIdempotencyKey = idempotencyKey;
    lastConsentVersion = consentVersion;
  }
}
