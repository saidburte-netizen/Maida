import 'dart:typed_data';

import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/registration/domain/registration_input.dart';
import 'package:maida_sacco/features/registration/domain/registration_repository.dart';

class FakeRegistrationRepository implements RegistrationRepository {
  RegistrationInput? lastInput;
  String? lastPhotoPath;
  Uint8List? lastPhotoBytes;
  int uploadCalls = 0;
  int completeCalls = 0;
  Object? uploadError;
  Object? completeError;
  MemberProfile? result;

  @override
  Future<String> uploadIdPhoto({
    required String userId,
    required Uint8List bytes,
  }) async {
    uploadCalls++;
    if (uploadError != null) throw uploadError!;
    lastPhotoBytes = bytes;
    lastPhotoPath = '$userId/id.jpg';
    return lastPhotoPath!;
  }

  @override
  Future<MemberProfile> completeRegistration({
    required RegistrationInput input,
    required String idPhotoPath,
  }) async {
    completeCalls++;
    if (completeError != null) throw completeError!;
    lastInput = input;
    return result ??
        MemberProfile(
          id: 'fake-user',
          memberNo: 'MD-000001',
          fullName: input.fullName,
          status: MemberStatus.pendingReview,
          roles: const {StaffRole.member},
          town: input.town,
          occupation: input.occupation,
          idPhotoPath: idPhotoPath,
        );
  }
}
