import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/router/app_router.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';

MemberProfile _profile({
  required MemberStatus status,
  Set<StaffRole> roles = const {StaffRole.member},
}) {
  return MemberProfile(
    id: 'member-1',
    memberNo: 'M-001',
    fullName: 'Test User',
    status: status,
    roles: roles,
  );
}

void main() {
  group('resolveRedirect staff bypass', () {
    test('staff draft is sent to home, not register', () {
      final result = resolveRedirect(
        location: '/register',
        signedIn: true,
        profile: _profile(
          status: MemberStatus.draft,
          roles: const {StaffRole.member, StaffRole.admin},
        ),
        profileLoading: false,
        languageChosen: true,
        onboardingSeen: true,
      );
      expect(result, '/home');
    });

    test('staff pending review is sent to home, not under-review', () {
      final result = resolveRedirect(
        location: '/under-review',
        signedIn: true,
        profile: _profile(
          status: MemberStatus.pendingReview,
          roles: const {StaffRole.member, StaffRole.secretary},
        ),
        profileLoading: false,
        languageChosen: true,
        onboardingSeen: true,
      );
      expect(result, '/home');
    });

    test('staff rejected/suspended can access home', () {
      for (final status in [MemberStatus.rejected, MemberStatus.suspended]) {
        final result = resolveRedirect(
          location: '/account-status',
          signedIn: true,
          profile: _profile(
            status: status,
            roles: const {StaffRole.member, StaffRole.treasurer},
          ),
          profileLoading: false,
          languageChosen: true,
          onboardingSeen: true,
        );
        expect(result, '/home', reason: status.name);
      }
    });

    test('staff with no member row reaches /home', () {
      // Staff-only account: role exists but member registration was never
      // completed (synthetic profile from get_my_profile fallback).
      final result = resolveRedirect(
        location: '/login',
        signedIn: true,
        profile: _profile(
          status: MemberStatus.draft,
          roles: const {StaffRole.member, StaffRole.admin},
        ),
        profileLoading: false,
        languageChosen: true,
        onboardingSeen: true,
      );
      expect(result, '/home');
    });

    test('staff can access staff and home routes', () {
      final staff = _profile(
        status: MemberStatus.pendingReview,
        roles: const {StaffRole.member, StaffRole.admin},
      );
      expect(
        resolveRedirect(
          location: '/staff',
          signedIn: true,
          profile: staff,
          profileLoading: false,
          languageChosen: true,
          onboardingSeen: true,
        ),
        isNull,
      );
      expect(
        resolveRedirect(
          location: '/home',
          signedIn: true,
          profile: staff,
          profileLoading: false,
          languageChosen: true,
          onboardingSeen: true,
        ),
        isNull,
      );
    });
  });

  group('resolveRedirect normal member flow', () {
    test('draft member is sent to register', () {
      final result = resolveRedirect(
        location: '/home',
        signedIn: true,
        profile: _profile(status: MemberStatus.draft),
        profileLoading: false,
        languageChosen: true,
        onboardingSeen: true,
      );
      expect(result, '/register');
    });

    test('pending review member is sent to under-review', () {
      final result = resolveRedirect(
        location: '/home',
        signedIn: true,
        profile: _profile(status: MemberStatus.pendingReview),
        profileLoading: false,
        languageChosen: true,
        onboardingSeen: true,
      );
      expect(result, '/under-review');
    });

    test('pending review member can stay on under-review', () {
      final result = resolveRedirect(
        location: '/under-review',
        signedIn: true,
        profile: _profile(status: MemberStatus.pendingReview),
        profileLoading: false,
        languageChosen: true,
        onboardingSeen: true,
      );
      expect(result, isNull);
    });

    test('rejected member is sent to account-status', () {
      final result = resolveRedirect(
        location: '/home',
        signedIn: true,
        profile: _profile(status: MemberStatus.rejected),
        profileLoading: false,
        languageChosen: true,
        onboardingSeen: true,
      );
      expect(result, '/account-status');
    });

    test('verified member is sent home from pre-auth route', () {
      final result = resolveRedirect(
        location: '/register',
        signedIn: true,
        profile: _profile(status: MemberStatus.verified),
        profileLoading: false,
        languageChosen: true,
        onboardingSeen: true,
      );
      expect(result, '/home');
    });

    test('non-staff verified member cannot access staff route', () {
      final result = resolveRedirect(
        location: '/staff',
        signedIn: true,
        profile: _profile(status: MemberStatus.verified),
        profileLoading: false,
        languageChosen: true,
        onboardingSeen: true,
      );
      expect(result, '/home');
    });

    test('needs_changes member is sent to needs-changes screen', () {
      final result = resolveRedirect(
        location: '/home',
        signedIn: true,
        profile: _profile(status: MemberStatus.needsChanges),
        profileLoading: false,
        languageChosen: true,
        onboardingSeen: true,
      );
      expect(result, '/needs-changes');
    });
  });
}
