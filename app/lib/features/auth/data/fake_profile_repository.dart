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

  @override
  Future<void> updateMyProfile({
    required String fullName,
    String? email,
    String? town,
    String? occupation,
  }) async {
    final current = profile;
    if (current == null) return;
    profile = MemberProfile(
      id: current.id,
      memberNo: current.memberNo,
      fullName: fullName,
      status: current.status,
      roles: current.roles,
      phone: current.phone,
      email: email,
      town: town,
      occupation: occupation,
      idPhotoPath: current.idPhotoPath,
      createdAt: current.createdAt,
    );
  }
}
