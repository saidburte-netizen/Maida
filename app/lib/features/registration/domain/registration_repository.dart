import 'dart:typed_data';

import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'kyc_registration_draft.dart';
import 'registration_input.dart';

abstract class RegistrationRepository {
  Future<String> uploadIdPhoto({
    required String userId,
    required Uint8List bytes,
  });

  Future<MemberProfile> completeRegistration({
    required RegistrationInput input,
    required String idPhotoPath,
  });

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
