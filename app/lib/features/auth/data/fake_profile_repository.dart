import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/domain/profile_repository.dart';

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({this.profile});

  MemberProfile? profile;

  @override
  Future<MemberProfile?> getMyProfile() async => profile;

  @override
  Future<String?> createIdPhotoSignedUrl(String path) async =>
      'https://example.test/$path';
}
