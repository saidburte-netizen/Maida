import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/supabase_provider.dart';
import '../data/supabase_registration_repository.dart';
import '../domain/registration_repository.dart';

final registrationRepositoryProvider = Provider<RegistrationRepository>((ref) {
  return SupabaseRegistrationRepository(ref.watch(supabaseClientProvider));
});
