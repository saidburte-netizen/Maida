import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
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
        'p_phone': input.phone,
      },
    );
    if (response is Map<String, dynamic>)
      return MemberProfile.fromJson(response);
    if (response is Map)
      return MemberProfile.fromJson(response.cast<String, dynamic>());
    throw const ServerFailure();
  }
}
