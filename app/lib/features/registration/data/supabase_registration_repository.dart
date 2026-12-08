import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/registration/domain/kyc_registration_draft.dart';
import 'package:maida_sacco/features/registration/domain/registration_input.dart';
import 'package:maida_sacco/features/registration/domain/registration_repository.dart';

class SupabaseRegistrationRepository implements RegistrationRepository {
  SupabaseRegistrationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<String> uploadIdPhoto({
    required String userId,
    required Uint8List bytes,
  }) async {
    if (bytes.length > 800 * 1024) {
      throw const ValidationFailure();
    }
    final path = '$userId/id.jpg';
    await _client.storage
        .from('member-ids')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
    return path;
  }

  @override
  Future<MemberProfile> completeRegistration({
    required RegistrationInput input,
    required String idPhotoPath,
  }) async {
    final response = await _client.rpc<dynamic>(
      'complete_registration',
      params: {
        'p_full_name': input.fullName,
        'p_email': input.email,
        'p_town': input.town,
        'p_occupation': input.occupation,
        'p_referrer_member_no': input.referrerMemberNo,
        'p_id_photo_path': idPhotoPath,
      },
    );
    if (response is Map<String, dynamic>)
      return MemberProfile.fromJson(response);
    if (response is Map)
      return MemberProfile.fromJson(response.cast<String, dynamic>());
    throw const ServerFailure();
  }

  @override
  Future<String> saveKycDraft({required KycRegistrationDraft draft}) async {
    final response = await _client.rpc<Map<String, dynamic>>(
      'save_registration_draft',
      params: draft.toRpcParams(),
    );
    final submissionId = response['submission_id'];
    if (submissionId is! String || submissionId.isEmpty) {
      throw const ServerFailure();
    }
    return submissionId;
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
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw const ValidationFailure();
    }
    if (!RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89aAbB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
    ).hasMatch(documentId)) {
      throw const ValidationFailure();
    }
    if (documentType == KycDocumentType.livenessSelfie &&
        livenessMetadata == null) {
      throw const ValidationFailure();
    }
    final fileName = '${documentType.value}_$documentId.jpg';
    final path = '$userId/$submissionId/$fileName';
    await _client.storage
        .from('member-ids')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
    await _client.rpc<Map<String, dynamic>>(
      'register_kyc_document',
      params: {
        'p_submission_id': submissionId,
        'p_doc_type': documentType.value,
        'p_storage_path': path,
        'p_sha256': sha256.convert(bytes).toString(),
        'p_size_bytes': bytes.length,
        'p_liveness_meta': livenessMetadata,
      },
    );
  }

  @override
  Future<void> submitKycRegistration({
    required String submissionId,
    required String idempotencyKey,
    required String consentVersion,
  }) async {
    await _client.rpc<Map<String, dynamic>>(
      'submit_registration',
      params: {
        'p_submission_id': submissionId,
        'p_idempotency_key': idempotencyKey,
        'p_consent': true,
        'p_consent_version': consentVersion,
      },
    );
  }
}
