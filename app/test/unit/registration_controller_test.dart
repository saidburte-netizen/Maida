import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as image;
import 'package:maida_sacco/features/auth/data/fake_auth_repository.dart';
import 'package:maida_sacco/features/auth/domain/app_user.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/features/registration/data/fake_registration_repository.dart';
import 'package:maida_sacco/features/registration/domain/kyc_registration_draft.dart';
import 'package:maida_sacco/features/registration/domain/registration_repository.dart';
import 'package:maida_sacco/features/registration/presentation/registration_controller.dart';
import 'package:maida_sacco/features/registration/presentation/registration_providers.dart';
import 'package:maida_sacco/features/registration/presentation/registration_screen.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeRegistrationRepository registrationRepository;
  late ProviderContainer container;
  late ProviderSubscription<RegistrationState> subscription;

  setUp(() {
    authRepository = FakeAuthRepository(
      user: const AppUser(id: 'member-1', phone: '+251900000000'),
    );
    registrationRepository = FakeRegistrationRepository();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepository),
        registrationRepositoryProvider.overrideWithValue(
          registrationRepository,
        ),
      ],
    );
    subscription = container.listen(registrationControllerProvider, (_, __) {});
  });

  tearDown(() async {
    subscription.close();
    container.dispose();
    await authRepository.dispose();
  });

  test('KYC submission is blocked until every document is uploaded', () async {
    final controller = container.read(registrationControllerProvider.notifier);
    await controller.saveKycDraft(_draft);

    expect(await controller.submitKycRegistration(consent: true), isFalse);
    expect(registrationRepository.lastIdempotencyKey, isNull);
  });

  test('document upload retry keeps the same document id', () async {
    final controller = container.read(registrationControllerProvider.notifier);
    await controller.saveKycDraft(_draft);
    final file = await _createJpeg();
    addTearDown(() async {
      if (await file.parent.exists()) await file.parent.delete(recursive: true);
    });
    registrationRepository.kycError = const SocketException('offline');

    expect(
      await controller.uploadKycDocument(
        documentType: KycDocumentType.idFront,
        localPath: file.path,
      ),
      isFalse,
    );
    final failedDocumentId = container
        .read(registrationControllerProvider)
        .pendingKycDocumentIds[KycDocumentType.idFront];
    expect(failedDocumentId, isNotNull);

    registrationRepository.kycError = null;
    expect(
      await controller.uploadKycDocument(
        documentType: KycDocumentType.idFront,
        localPath: file.path,
      ),
      isTrue,
    );
    expect(
      registrationRepository.uploadedKycDocumentIds[KycDocumentType.idFront],
      failedDocumentId,
    );
    controller.replaceKycDocument(KycDocumentType.idFront);
    expect(
      container
          .read(registrationControllerProvider)
          .uploadedKycDocuments
          .contains(KycDocumentType.idFront),
      isFalse,
    );
  });

  testWidgets('registration guides members through personal details first', (
    tester,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const RegistrationScreen(),
        ),
      ),
    );

    expect(find.text('Date of birth'), findsOneWidget);
    expect(find.text('Personal details'), findsOneWidget);
    expect(find.text('Town'), findsNothing);
    expect(find.text('ID front'), findsNothing);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Personal details'), findsOneWidget);
  });

  testWidgets('registration autosaves edited fields after a short pause', (
    tester,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const RegistrationScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(1), 'Updated Name');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(registrationRepository.lastKycDraft?.fullName, 'Updated Name');
  });

  testWidgets('registration restores the server draft after reopening', (
    tester,
  ) async {
    registrationRepository.savedKycDraft = SavedKycDraft(
      submissionId: 'draft-1',
      draft: _draft,
      uploadedDocuments: {KycDocumentType.idFront, KycDocumentType.idBack},
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const RegistrationScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test Member'), findsOneWidget);
    expect(find.text('1990-01-01'), findsOneWidget);
    expect(
      container.read(registrationControllerProvider).kycSubmissionId,
      'draft-1',
    );
    expect(
      container.read(registrationControllerProvider).uploadedKycDocuments,
      {KycDocumentType.idFront, KycDocumentType.idBack},
    );
  });
}

final _draft = KycRegistrationDraft(
  fullName: 'Test Member',
  town: 'Town',
  occupation: 'Worker',
  dateOfBirth: DateTime(1990),
  gender: 'prefer_not_to_say',
  idType: 'national_id',
  idNumber: '123456',
  region: 'Region',
  zone: 'Zone',
  woreda: 'Woreda',
);

Future<File> _createJpeg() async {
  final directory = await Directory.systemTemp.createTemp('maida-kyc-test-');
  final file = File('${directory.path}/document.jpg');
  final bytes = image.encodeJpg(image.Image(width: 2, height: 2));
  await file.writeAsBytes(bytes);
  return file;
}
