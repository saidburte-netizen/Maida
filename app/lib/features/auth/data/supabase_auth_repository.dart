import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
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
  Future<void> signUpWithPassword({
    required String email,
    String? phone,
    String? fullName,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPhone = phone?.trim();
    try {
      final response = await _client.functions.invoke(
        'public-signup',
        body: {
          'email': normalizedEmail,
          'password': password,
          if (normalizedPhone != null && normalizedPhone.isNotEmpty)
            'phone': normalizedPhone,
          if (fullName != null && fullName.trim().isNotEmpty)
            'full_name': fullName.trim(),
        },
      );
      final data = response.data;
      if (data is Map && data['error'] != null) {
        throw const ServerFailure();
      }
    } on FunctionException catch (error) {
      throw _functionFailure(error);
    }
    await signInWithPassword(identifier: normalizedEmail, password: password);
  }

  @override
  Future<void> signInWithPassword({
    required String identifier,
    required String password,
  }) async {
    final value = identifier.trim();
    if (value.contains('@')) {
      await _client.auth.signInWithPassword(
        email: value.toLowerCase(),
        password: password,
      );
      return;
    }
    await _client.auth.signInWithPassword(phone: value, password: password);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const UnauthorizedFailure();
    // Verify the current password by re-authenticating with the identity
    // stored on the account before applying the new password.
    if (user.email != null && user.email!.isNotEmpty) {
      await _client.auth.signInWithPassword(
        email: user.email!,
        password: currentPassword,
      );
    } else if (user.phone != null && user.phone!.isNotEmpty) {
      await _client.auth.signInWithPassword(
        phone: user.phone!,
        password: currentPassword,
      );
    } else {
      throw const UnauthorizedFailure();
    }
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

  static AppFailure _functionFailure(FunctionException error) {
    dynamic details = error.details;
    if (details is String) {
      try {
        details = details.isEmpty ? null : jsonDecode(details);
      } catch (_) {
        // Fall back to status and string matching below.
      }
    }
    if (details is Map) {
      final body = details['error'];
      if (body is Map) {
        final code = body['code']?.toString();
        final message = body['message']?.toString();
        switch (code) {
          case 'validation_failed':
            return ValidationFailure('validation_failed', message);
          case 'conflict':
            return ConflictFailure('conflict', message);
          case 'forbidden':
            return ForbiddenFailure('forbidden', message);
          case 'unauthorized':
            return const UnauthorizedFailure();
          case 'not_found':
            return ValidationFailure('not_found', message);
          case 'internal_error':
          case 'configuration_error':
            return ServerFailure(code ?? 'server', message);
        }
      }
    }
    if (error.status == 401 || error.status == 403) {
      return const ForbiddenFailure();
    }
    if (error.status == 400 || error.status == 409 || error.status == 422) {
      return const ValidationFailure();
    }
    if (error.status == 429) return const RateLimitedFailure();
    return const ServerFailure();
  }
}
