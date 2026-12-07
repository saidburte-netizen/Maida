import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/router/app_router.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';

void main() {
  MemberProfile profile(MemberStatus status, {bool staff = false}) {
    return MemberProfile(
      id: 'test-user',
      memberNo: '',
      fullName: 'Test User',
      status: status,
      roles: staff
          ? {StaffRole.member, StaffRole.secretary}
          : {StaffRole.member},
    );
  }

  String? redirect(String location, MemberProfile currentProfile) {
    return resolveRedirect(
      location: location,
      signedIn: true,
      profile: currentProfile,
      profileLoading: false,
      languageChosen: true,
      onboardingSeen: true,
    );
  }

  test('staff bypass registration and review status redirects', () {
    for (final status in [MemberStatus.draft, MemberStatus.pendingReview]) {
      final staffProfile = profile(status, staff: true);
      expect(redirect('/register', staffProfile), '/home');
      expect(redirect('/under-review', staffProfile), '/home');
    }
  });

  test('members still follow registration and review redirects', () {
    expect(redirect('/home', profile(MemberStatus.draft)), '/register');
    expect(
      redirect('/register', profile(MemberStatus.pendingReview)),
      '/under-review',
    );
  });
}
