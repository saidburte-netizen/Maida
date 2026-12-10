import 'member_profile.dart';

abstract class ProfileRepository {
  Future<MemberProfile?> getMyProfile();
  Future<MemberProfile> updateMyProfile({
    required String fullName,
    required String email,
    required String town,
    required String occupation,
  });
  Future<String?> createIdPhotoSignedUrl(String path);
  Future<void> updateMyProfile({
    required String fullName,
    String? email,
    String? town,
    String? occupation,
  });
}
