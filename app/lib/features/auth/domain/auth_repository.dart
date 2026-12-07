import 'app_user.dart';

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();
  AppUser? get currentUser;
  Future<void> signInWithGoogle();
  Future<void> sendOtp(String phone);
  Future<void> verifyOtp(String phone, String token);
  Future<void> changePassword(String password);
  Future<void> signOut();
}
