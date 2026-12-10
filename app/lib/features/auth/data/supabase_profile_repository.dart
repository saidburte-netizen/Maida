import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/domain/profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<MemberProfile?> getMyProfile() async {
    final response = await _client.rpc<dynamic>('get_my_profile');
    if (response == null) return null;
    if (response is Map<String, dynamic>)
      return MemberProfile.fromJson(response);
    if (response is Map)
      return MemberProfile.fromJson(response.cast<String, dynamic>());
    return null;
  }

  @override
  Future<MemberProfile> updateMyProfile({
    required String fullName,
    required String email,
    required String town,
    required String occupation,
  }) async {
    final response = await _client.rpc<dynamic>(
      'update_my_profile',
      params: {
        'p_full_name': fullName,
        'p_email': email,
        'p_town': town,
        'p_occupation': occupation,
      },
    );
    if (response is Map<String, dynamic>) {
      return MemberProfile.fromJson(response);
    }
    if (response is Map) {
      return MemberProfile.fromJson(response.cast<String, dynamic>());
    }
    throw const ServerFailure();
  }

  @override
  Future<String?> createIdPhotoSignedUrl(String path) async {
    if (path.isEmpty) return null;
    return _client.storage.from('member-ids').createSignedUrl(path, 120);
  }

  @override
  Future<void> updateMyProfile({
    required String fullName,
    String? email,
    String? town,
    String? occupation,
  }) async {
    await _client.rpc<dynamic>(
      'update_my_profile',
      params: {
        'p_full_name': fullName,
        'p_email': email,
        'p_town': town,
        'p_occupation': occupation,
      },
    );
  }
}
