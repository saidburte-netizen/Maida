import 'dart:typed_data';

import 'kyc_models.dart';

abstract class KycRepository {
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
}
