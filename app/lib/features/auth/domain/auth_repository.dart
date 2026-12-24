import 'app_user.dart';

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();
  AppUser? get currentUser;

  /// Creates a confirmed email/password account, optionally with a phone
  /// identity, then signs it in. No verification code or email confirmation is involved.
  Future<void> signUpWithPassword({
    required String email,
    String? phone,
    String? fullName,
    required String password,
  });

  /// Signs in with either an email address or a phone number plus password.
  Future<void> signInWithPassword({
    required String identifier,
    required String password,
  });

  /// Re-authenticates with the current password before changing it.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> signOut();
  Future<void> signOutEverywhere();
}
