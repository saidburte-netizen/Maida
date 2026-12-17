import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/registration/data/supabase_registration_repository.dart';
import 'package:maida_sacco/features/registration/domain/registration_repository.dart';
import 'package:maida_sacco/features/registration/domain/kyc_submission_status.dart';

final registrationRepositoryProvider = Provider<RegistrationRepository>((ref) {
  return SupabaseRegistrationRepository(ref.watch(supabaseClientProvider));
});

final latestKycStatusProvider =
    FutureProvider.autoDispose<KycSubmissionStatus?>((ref) {
      return ref.watch(registrationRepositoryProvider).fetchLatestKycStatus();
    });

final myKycStatusProvider = FutureProvider.autoDispose<MyKycStatus>((ref) {
  return ref.watch(registrationRepositoryProvider).fetchMyKycStatus();
});
