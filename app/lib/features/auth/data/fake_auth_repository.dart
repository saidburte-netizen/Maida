import 'dart:async';

import 'package:maida_sacco/features/auth/domain/app_user.dart';
import 'package:maida_sacco/features/auth/domain/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? user}) : _user = user;

  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();
  AppUser? _user;
  Object? signUpError;
  Object? signInWithPasswordError;
  Object? changePasswordError;
  int signUpCalls = 0;
  int signInCalls = 0;
  int changePasswordCalls = 0;
  String? lastCurrentPassword;
  String? lastNewPassword;
  String? lastPhone;
  String? lastFullName;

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
  Future<void> signUpWithPassword({
    required String email,
    String? phone,
    String? fullName,
    required String password,
  }) async {
    signUpCalls++;
    lastPhone = phone;
    lastFullName = fullName;
    if (signUpError != null) throw signUpError!;
    if (password.length < 8) throw const FormatException('weak');
    emit(AppUser(id: 'fake-user', phone: phone ?? email));
  }

  @override
  Future<void> signInWithPassword({
    required String identifier,
    required String password,
  }) async {
    signInCalls++;
    if (signInWithPasswordError != null) throw signInWithPasswordError!;
    if (password.length < 8) throw const FormatException('invalid');
    emit(AppUser(id: 'fake-user', phone: identifier));
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    changePasswordCalls++;
    lastCurrentPassword = currentPassword;
    lastNewPassword = newPassword;
    if (changePasswordError != null) throw changePasswordError!;
    if (currentPassword.length < 8 || newPassword.length < 8) {
      throw const FormatException('weak');
    }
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
