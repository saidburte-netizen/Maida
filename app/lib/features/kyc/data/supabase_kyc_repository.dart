import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/kyc/domain/kyc_models.dart';
import 'package:maida_sacco/features/kyc/domain/kyc_repository.dart';

class SupabaseKycRepository implements KycRepository {
  SupabaseKycRepository(this._client);

  final SupabaseClient _client;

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
