import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/registration/domain/kyc_registration_draft.dart';
import 'package:maida_sacco/features/registration/domain/registration_repository.dart';
import 'package:maida_sacco/features/registration/domain/kyc_submission_status.dart';

class SupabaseRegistrationRepository implements RegistrationRepository {
  SupabaseRegistrationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<SavedKycDraft?> fetchLatestKycDraft() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const UnauthorizedFailure();

    final submission = await _client
        .from('kyc_submissions')
        .select('id')
        .eq('member_id', userId)
        .eq('status', 'draft')
        .order('version', ascending: false)
        .limit(1)
        .maybeSingle();
    if (submission == null) return null;
    final submissionId = submission['id'] as String;

    final member = await _client
        .from('members')
        .select('full_name,email,town,occupation')
        .eq('id', userId)
        .maybeSingle();
    if (member == null) throw const ServerFailure();

    final profile = await _client
        .from('members_kyc_profile')
        .select(
          'date_of_birth,gender,id_type,id_number,region,zone,woreda,kebele,'
          'referrer_member_no',
        )
        .eq('submission_id', submissionId)
        .maybeSingle();
    final documents = await _client
        .from('kyc_documents')
        .select('doc_type,status')
        .eq('submission_id', submissionId);
    final uploadedDocuments = <KycDocumentType>{};
    for (final document in documents) {
      if (document['status'] != 'pending' && document['status'] != 'approved') {
        continue;
      }
      final type = document['doc_type'] as String?;
      for (final documentType in KycDocumentType.values) {
        if (documentType.value == type) uploadedDocuments.add(documentType);
      }
    }

    final row = profile ?? const <String, dynamic>{};
    return SavedKycDraft(
      submissionId: submissionId,
      uploadedDocuments: uploadedDocuments,
      draft: KycRegistrationDraft(
        fullName: _text(member['full_name']),
        email: member['email'] as String?,
        town: _text(member['town']),
        occupation: _text(member['occupation']),
        dateOfBirth: DateTime.tryParse(_text(row['date_of_birth'])),
        gender: _text(row['gender']).isEmpty
            ? 'prefer_not_to_say'
            : _text(row['gender']),
        idType: _text(row['id_type']).isEmpty
            ? 'fayida'
            : _text(row['id_type']),
        idNumber: _text(row['id_number']),
        region: _text(row['region']),
        zone: _text(row['zone']),
        woreda: _text(row['woreda']),
        kebele: _nullableText(row['kebele']),
        referrerMemberNo: _nullableText(row['referrer_member_no']),
      ),
    );
  }

  @override
  Future<KycSubmissionStatus?> fetchLatestKycStatus() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const UnauthorizedFailure();

    final response = await _client
        .from('kyc_submissions')
        .select(
          'id,status,submitted_at,decided_at,decision_reason,'
          'kyc_documents(doc_type,status,reject_reason,created_at)',
        )
        .eq('member_id', userId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return response == null ? null : KycSubmissionStatus.fromJson(response);
  }

  @override
  Future<MyKycStatus> fetchMyKycStatus() async {
    final response = await _client.rpc<Map<String, dynamic>>(
      'get_my_kyc_status',
    );
    return MyKycStatus.fromJson(response);
  }

  static String _text(Object? value) => value as String? ?? '';

  static String? _nullableText(Object? value) {
    final text = _text(value);
    return text.isEmpty ? null : text;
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

  @override
  Future<void> resubmitRegistration({
    required String submissionId,
    required String idempotencyKey,
  }) async {
    await _client.rpc<Map<String, dynamic>>(
      'resubmit_registration',
      params: {
        'p_submission_id': submissionId,
        'p_idempotency_key': idempotencyKey,
      },
    );
  }
}
