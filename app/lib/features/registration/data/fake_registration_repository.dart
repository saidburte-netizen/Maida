import 'dart:typed_data';

import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/registration/domain/kyc_registration_draft.dart';
import 'package:maida_sacco/features/registration/domain/registration_input.dart';
import 'package:maida_sacco/features/registration/domain/registration_repository.dart';

class FakeRegistrationRepository implements RegistrationRepository {
  RegistrationInput? lastInput;
  String? lastPhotoPath;
  Uint8List? lastPhotoBytes;
  int uploadCalls = 0;
  int completeCalls = 0;
  KycRegistrationDraft? lastKycDraft;
  String? lastSubmissionId;
  String? lastIdempotencyKey;
  String? lastConsentVersion;
  final uploadedKycDocuments = <KycDocumentType>[];
  final uploadedKycDocumentIds = <KycDocumentType, String>{};
  Object? uploadError;
  Object? completeError;
  Object? kycError;
  MemberProfile? result;

  @override
  Future<String> uploadIdPhoto({
    required String userId,
    required Uint8List bytes,
  }) async {
    uploadCalls++;
    if (uploadError != null) throw uploadError!;
    lastPhotoBytes = bytes;
    lastPhotoPath = '$userId/id.jpg';
    return lastPhotoPath!;
  }

  @override
  Future<MemberProfile> completeRegistration({
    required RegistrationInput input,
    required String idPhotoPath,
  }) async {
    completeCalls++;
    if (completeError != null) throw completeError!;
    lastInput = input;
    return result ??
        MemberProfile(
          id: 'fake-user',
          memberNo: 'MD-000001',
          fullName: input.fullName,
          status: MemberStatus.pendingReview,
          roles: const {StaffRole.member},
          town: input.town,
          occupation: input.occupation,
          idPhotoPath: idPhotoPath,
        );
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
