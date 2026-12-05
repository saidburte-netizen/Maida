import 'app_user.dart';

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();
  AppUser? get currentUser;
  Future<void> signInWithGoogle();
  Future<void> sendOtp(String phone);
  Future<void> verifyOtp(String phone, String token);
  Future<void> signUpWithPassword({
    required String phone,
    required String password,
  });
  Future<void> signInWithPassword({
    required String phone,
    required String password,
  });
  Future<void> sendPasswordResetOtp(String phone);
  Future<void> resetPasswordWithOtp({
    required String phone,
    required String token,
    required String newPassword,
  });
  Future<void> changePassword({
    required String phone,
    required String currentPassword,
    required String newPassword,
  });
  Future<void> signOut();
  Future<void> signOutEverywhere();
}
