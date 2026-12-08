import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/kyc/domain/kyc_models.dart';
import 'package:maida_sacco/features/kyc/domain/kyc_repository.dart';

class SupabaseKycRepository implements KycRepository {
  SupabaseKycRepository(this._client);

  final SupabaseClient _client;

  // ---------------------------------------------------------------------------
  // Legacy simple KYC flow (kept until slice A replaces it).
  // ---------------------------------------------------------------------------

  @override
  Future<List<KycDocument>> listMine() async {
    final response = await _client.rpc<dynamic>('list_my_kyc_documents');
    return _list(response, KycDocument.fromJson);
  }

  @override
  Future<KycDocument> submit({
    required String docType,
    required Uint8List bytes,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const UnauthorizedFailure();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final path = '$userId/${docType}_$stamp.jpg';
    await _client.storage
        .from('kyc-documents')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ),
        );
    final response = await _client.rpc<dynamic>(
      'submit_kyc_document',
      params: {'p_doc_type': docType, 'p_storage_path': path},
    );
    return _one(response);
  }

  @override
  Future<List<KycQueueItem>> queue({String status = 'pending'}) async {
    final response = await _client.rpc<dynamic>(
      'list_kyc_queue',
      params: {'p_status': status, 'p_limit': 200, 'p_offset': 0},
    );
    return _list(response, KycQueueItem.fromJson);
  }

  @override
  Future<void> review({
    required String documentId,
    required String decision,
    String? note,
  }) async {
    await _client.rpc<dynamic>(
      'review_kyc_document',
      params: {
        'p_document_id': documentId,
        'p_decision': decision,
        'p_note': note,
      },
    );
  }

  @override
  Future<String> signedUrl(String documentId) async {
    final response = await _client.functions.invoke(
      'kyc-signed-url',
      body: {'document_id': documentId},
    );
    final data = response.data;
    if (data is Map) {
      final url = data['signed_url'] ?? data['signedUrl'];
      if (url is String && url.isNotEmpty) return url;
    }
    throw const ServerFailure();
  }

  // ---------------------------------------------------------------------------
  // New submission-based KYC flow.
  // ---------------------------------------------------------------------------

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
  Future<KycSubmissionDocument> registerDocument({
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
    return KycSubmissionDocument.fromJson((res as Map).cast<String, dynamic>());
  }

  @override
  Future<KycSubmission> submitSubmission(String submissionId) async {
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

  @override
  Future<Map<String, dynamic>> getMySubmission() async {
    final res = await _client.rpc<dynamic>('get_my_kyc_submission');
    return (res as Map).cast<String, dynamic>();
  }

  @override
  Future<String> createSignedDocumentUrl(String storagePath) async {
    // Staff document access must be audited before opening the file.
    // Call getSubmissionDetail(submissionId) first; this method only mints the URL.
    final signed = await _client.storage
        .from('member-ids')
        .createSignedUrl(storagePath, 60);
    return signed;
  }

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) => parse(item.cast<String, dynamic>()))
          .toList();
    }
    if (value is Map) return [parse(value.cast<String, dynamic>())];
    throw const ServerFailure();
  }

  static KycDocument _one(Object? value) {
    if (value is Map) {
      return KycDocument.fromJson(value.cast<String, dynamic>());
    }
    throw const ServerFailure();
  }
}
