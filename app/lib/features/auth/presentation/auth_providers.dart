import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/auth/data/supabase_auth_repository.dart';
import 'package:maida_sacco/features/auth/data/supabase_profile_repository.dart';
import 'package:maida_sacco/features/auth/domain/app_user.dart';
import 'package:maida_sacco/features/auth/domain/auth_repository.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/domain/profile_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return SupabaseAuthRepository(ref.watch(supabaseClientProvider));
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return SupabaseProfileRepository(ref.watch(supabaseClientProvider));
});

final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

final profileProvider = FutureProvider<MemberProfile?>((ref) async {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return null;
  final profile = await ref.watch(profileRepositoryProvider).getMyProfile();
  if (profile != null && profile.isStaff && !profile.staffActive) {
    // A disabled staff account is immediately signed out and loses access.
    await ref.read(authRepositoryProvider).signOut();
    return null;
  }
  return profile;
});
