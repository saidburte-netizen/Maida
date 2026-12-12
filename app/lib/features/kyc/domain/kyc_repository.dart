import 'dart:typed_data';

import 'kyc_models.dart';

abstract class KycRepository {
  // Legacy simple KYC flow (kept until slice A replaces it).
  Future<List<KycDocument>> listMine();
  Future<KycDocument> submit({
    required String docType,
    required Uint8List bytes,
  });
  Future<List<KycQueueItem>> queue({String status = 'pending'});
  Future<void> review({
    required String documentId,
    required String decision,
    String? note,
  });
  Future<String> signedUrl(String documentId);

  // New submission-based KYC flow.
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
  });

  Future<KycSubmissionDocument> registerDocument({
    required String submissionId,
    required String docType,
    required String storagePath,
    required String sha256,
    required int sizeBytes,
    Map<String, dynamic> livenessMeta = const {},
  });

  Future<KycSubmission> submitSubmission(String submissionId);
  Future<void> reviewDocument({
    required String documentId,
    required String decision,
    required String? reason,
  });
  Future<void> decideRegistration({
    required String submissionId,
    required String decision,
    required String? reason,
  });
  Future<Map<String, dynamic>> getSubmissionDetail(String submissionId);
  Future<List<Map<String, dynamic>>> getReviewQueue({String? status});
  Future<Map<String, dynamic>> getMySubmission();

  /// Creates a short-lived signed URL (60s) for a KYC document.
  /// Callers must fetch submission detail first so staff views are audited.
  Future<String> createSignedDocumentUrl(String storagePath);
}
