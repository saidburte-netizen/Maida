import 'dart:typed_data';

import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'registration_input.dart';

abstract class RegistrationRepository {
  Future<String> uploadIdPhoto({
    required String userId,
    required Uint8List bytes,
  });

  Future<MemberProfile> completeRegistration({
    required RegistrationInput input,
    required String idPhotoPath,
  });
}
