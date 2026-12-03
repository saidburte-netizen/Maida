import 'member_profile.dart';

abstract class ProfileRepository {
  Future<MemberProfile?> getMyProfile();
  Future<String?> createIdPhotoSignedUrl(String path);
}
