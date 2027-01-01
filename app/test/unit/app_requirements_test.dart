import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/features/app_update/domain/app_requirements.dart';
import 'package:maida_sacco/features/app_update/presentation/app_update_providers.dart';

void main() {
  test('requires update when installed build is below minimum', () {
    const requirements = AppRequirements(minBuild: 33, storeUrl: '');
    expect(requirements.requiresUpdate(32), isTrue);
    expect(requirements.requiresUpdate(33), isFalse);
    expect(requirements.requiresUpdate(34), isFalse);
  });

  test('falls back to the Play Store listing when store_url is empty', () {
    const requirements = AppRequirements(minBuild: 33, storeUrl: '');
    expect(requirements.effectiveStoreUrl, AppRequirements.defaultPlayStoreUrl);
    const configured = AppRequirements(
      minBuild: 33,
      storeUrl: 'https://example.test/store',
    );
    expect(configured.effectiveStoreUrl, 'https://example.test/store');
  });

  test('parses the RPC payload', () {
    final requirements = AppRequirements.fromJson({
      'min_build': 33,
      'store_url': '',
    });
    expect(requirements.minBuild, 33);
    expect(requirements.storeUrl, isEmpty);
  });

  test('update gate blocks an installed build below the minimum', () async {
    final container = ProviderContainer(
      overrides: [
        appRequirementsProvider.overrideWith(
          (ref) async => const AppRequirements(minBuild: 33, storeUrl: ''),
        ),
        installedBuildNumberProvider.overrideWith((ref) async => 32),
      ],
    );
    addTearDown(container.dispose);
    expect(await container.read(appUpdateRequiredProvider.future), isTrue);
  });

  test('update gate allows a build at the minimum', () async {
    final container = ProviderContainer(
      overrides: [
        appRequirementsProvider.overrideWith(
          (ref) async => const AppRequirements(minBuild: 33, storeUrl: ''),
        ),
        installedBuildNumberProvider.overrideWith((ref) async => 33),
      ],
    );
    addTearDown(container.dispose);
    expect(await container.read(appUpdateRequiredProvider.future), isFalse);
  });

  test('update gate fails open when requirements fail', () async {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        appRequirementsProvider.overrideWith(
          (ref) async => throw Exception('offline'),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(await container.read(appUpdateRequiredProvider.future), isFalse);
  });
}
