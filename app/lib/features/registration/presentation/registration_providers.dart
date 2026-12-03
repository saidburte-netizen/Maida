import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/registration/data/supabase_registration_repository.dart';
import 'package:maida_sacco/features/registration/domain/registration_repository.dart';

final registrationRepositoryProvider = Provider<RegistrationRepository>((ref) {
  return SupabaseRegistrationRepository(ref.watch(supabaseClientProvider));
});
