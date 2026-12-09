import 'dart:async';

import 'package:maida_sacco/features/auth/domain/app_user.dart';
import 'package:maida_sacco/features/auth/domain/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? user}) : _user = user;

  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();
  AppUser? _user;
  Object? sendOtpError;
  Object? verifyOtpError;
  int sendOtpCalls = 0;
  int googleSignInCalls = 0;
  Object? googleSignInError;

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AppUser? get currentUser => _user;

  void emit(AppUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Future<void> signInWithGoogle() async {
    googleSignInCalls++;
    if (googleSignInError != null) throw googleSignInError!;
    emit(const AppUser(id: 'fake-google-user'));
  }

  @override
  Future<void> sendOtp(String phone) async {
    sendOtpCalls++;
    if (sendOtpError != null) throw sendOtpError!;
  }

  @override
  Future<void> verifyOtp(String phone, String token) async {
    if (verifyOtpError != null) throw verifyOtpError!;
    if (token != '123456') throw const FormatException('invalid');
    emit(AppUser(id: 'fake-user', phone: phone));
  }

  @override
  Future<void> signUpWithPassword({
    required String email,
    required String password,
  }) async {
    if (password.length < 8) throw const FormatException('weak');
    emit(AppUser(id: 'fake-user', phone: email));
  }

  @override
  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    if (password.length < 8) throw const FormatException('invalid');
    emit(AppUser(id: 'fake-user', phone: email));
  }

  @override
  Future<void> sendPasswordResetOtp(String phone) async {
    sendOtpCalls++;
  }

  @override
  Future<void> resetPasswordWithOtp({
    required String phone,
    required String token,
    required String newPassword,
  }) async {
    if (token != '123456') throw const FormatException('invalid');
    if (newPassword.length < 8) throw const FormatException('weak');
  }

  @override
  Future<void> changePassword({
    required String phone,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword.length < 8) throw const FormatException('invalid');
    if (newPassword.length < 8) throw const FormatException('weak');
  }

  @override
  Future<void> signOut() async {
    emit(null);
  }

  @override
  Future<void> signOutEverywhere() async {
    emit(null);
  }

  Future<void> dispose() => _controller.close();
}
