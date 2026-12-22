import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/app_update/domain/app_requirements.dart';

final appRequirementsProvider = FutureProvider<AppRequirements>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  final response = await client.rpc<dynamic>('get_app_requirements');
  if (response is Map) {
    return AppRequirements.fromJson(response.cast<String, dynamic>());
  }
  return const AppRequirements(minBuild: 0, storeUrl: '');
});

final installedBuildNumberProvider = FutureProvider<int>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return int.tryParse(info.buildNumber) ?? 0;
});

/// Fails open when requirements cannot be loaded so a network outage does not
/// permanently lock members out of the app.
final appUpdateRequiredProvider = FutureProvider<bool>((ref) async {
  try {
    final requirements = await ref.watch(appRequirementsProvider.future);
    final installedBuild = await ref.watch(installedBuildNumberProvider.future);
    return requirements.requiresUpdate(installedBuild);
  } catch (_) {
    return false;
  }
});
