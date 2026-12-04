import 'member_profile.dart';

abstract class ProfileRepository {
  Future<MemberProfile?> getMyProfile();
  Future<String?> createIdPhotoSignedUrl(String path);
  Future<void> updateMyProfile({
    required String fullName,
    String? email,
    String? town,
    String? occupation,
  });
}
