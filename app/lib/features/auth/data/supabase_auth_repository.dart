import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/features/auth/domain/app_user.dart';
import 'package:maida_sacco/features/auth/domain/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  Stream<AppUser?> authStateChanges() {
    return _client.auth.onAuthStateChange.map((state) {
      final user = state.session?.user;
      if (user == null) return null;
      return AppUser(id: user.id, phone: user.phone);
    });
  }

  @override
  AppUser? get currentUser {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return AppUser(id: user.id, phone: user.phone);
  }

  @override
  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'io.supabase.maida://login-callback/',
    );
  }

  @override
  Future<void> sendOtp(String phone) async {
    await _client.auth.signInWithOtp(phone: phone);
  }

  @override
  Future<void> verifyOtp(String phone, String token) async {
    await _client.auth.verifyOTP(phone: phone, token: token, type: OtpType.sms);
  }

  @override
  Future<void> signUpWithPassword({
    required String phone,
    required String password,
  }) async {
    await _client.auth.signUp(phone: phone, password: password);
  }

  @override
  Future<void> signInWithPassword({
    required String phone,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(phone: phone, password: password);
  }

  @override
  Future<void> sendPasswordResetOtp(String phone) async {
    await _client.auth.signInWithOtp(phone: phone);
  }

  @override
  Future<void> resetPasswordWithOtp({
    required String phone,
    required String token,
    required String newPassword,
  }) async {
    await _client.auth.verifyOTP(phone: phone, token: token, type: OtpType.sms);
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  @override
  Future<void> changePassword({
    required String phone,
    required String currentPassword,
    required String newPassword,
  }) async {
    // Re-authenticate before changing the password so a borrowed session can
    // never be used to take over the account.
    await _client.auth.signInWithPassword(
      phone: phone,
      password: currentPassword,
    );
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  @override
  Future<void> signOutEverywhere() async {
    await _client.auth.signOut(scope: SignOutScope.global);
  }
}
