import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/features/kyc/domain/kyc_models.dart';
import 'package:maida_sacco/features/kyc/domain/kyc_repository.dart';

class SupabaseKycRepository implements KycRepository {
  SupabaseKycRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<KycSubmission> saveDraft({
    required String? submissionId,
    required String fullName,
    required String? email,
    required String? phone,
    required DateTime dateOfBirth,
    required String? gender,
    required String idType,
    required String idNumber,
    required String region,
    required String zone,
    required String woreda,
    required String? kebele,
    required String occupation,
    required String? referrerMemberNo,
  }) async {
    final res = await _client.rpc<dynamic>(
      'save_registration_draft',
      params: {
        'p_submission_id': submissionId,
        'p_full_name': fullName,
        'p_email': email,
        'p_phone': phone,
        'p_date_of_birth': dateOfBirth.toIso8601String().split('T').first,
        'p_gender': gender,
        'p_id_type': idType,
        'p_id_number': idNumber,
        'p_region': region,
        'p_zone': zone,
        'p_woreda': woreda,
        'p_kebele': kebele,
        'p_occupation': occupation,
        'p_referrer_member_no': referrerMemberNo,
      },
    );
    return KycSubmission.fromJson((res as Map).cast<String, dynamic>());
  }

  @override
  Future<KycDocument> registerDocument({
    required String submissionId,
    required String docType,
    required String storagePath,
    required String sha256,
    required int sizeBytes,
    Map<String, dynamic> livenessMeta = const {},
  }) async {
    final res = await _client.rpc<dynamic>(
      'register_kyc_document',
      params: {
        'p_submission_id': submissionId,
        'p_doc_type': docType,
        'p_storage_path': storagePath,
        'p_sha256': sha256,
        'p_size_bytes': sizeBytes,
        'p_liveness_meta': livenessMeta,
      },
    );
    return KycDocument.fromJson((res as Map).cast<String, dynamic>());
  }

  @override
  Future<KycSubmission> submit(String submissionId) async {
    final res = await _client.rpc<dynamic>(
      'submit_registration',
      params: {'p_submission_id': submissionId},
    );
    return KycSubmission.fromJson((res as Map).cast<String, dynamic>());
  }

  @override
  Future<void> reviewDocument({
    required String documentId,
    required String decision,
    required String? reason,
  }) async {
    await _client.rpc<void>(
      'review_document',
      params: {
        'p_doc_id': documentId,
        'p_decision': decision,
        'p_reason': reason,
      },
    );
  }

  @override
  Future<void> decideRegistration({
    required String submissionId,
    required String decision,
    required String? reason,
  }) async {
    await _client.rpc<void>(
      'decide_registration',
      params: {
        'p_submission_id': submissionId,
        'p_decision': decision,
        'p_reason': reason,
      },
    );
  }

  @override
  Future<Map<String, dynamic>> getSubmissionDetail(String submissionId) async {
    final res = await _client.rpc<dynamic>(
      'get_submission_detail',
      params: {'p_submission_id': submissionId},
    );
    return (res as Map).cast<String, dynamic>();
  }

  @override
  Future<List<Map<String, dynamic>>> getReviewQueue({String? status}) async {
    final res = await _client.rpc<dynamic>(
      'get_review_queue',
      params: {'p_status': status, 'p_limit': 50, 'p_offset': 0},
    );
    final map = (res as Map).cast<String, dynamic>();
    final items = (map['items'] as List?) ?? const [];
    return items
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }
}
