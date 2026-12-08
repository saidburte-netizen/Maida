import 'kyc_models.dart';

abstract class KycRepository {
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

  Future<KycDocument> registerDocument({
    required String submissionId,
    required String docType,
    required String storagePath,
    required String sha256,
    required int sizeBytes,
    Map<String, dynamic> livenessMeta = const {},
  });

  Future<KycSubmission> submit(String submissionId);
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
}
