import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/registration/domain/kyc_submission_status.dart';
import 'package:maida_sacco/features/registration/presentation/registration_providers.dart';
import 'package:maida_sacco/features/registration/presentation/under_review_screen.dart';

void main() {
  testWidgets('shows own KYC status and document review reasons', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith((ref) async => null),
          myKycStatusProvider.overrideWith(
            (ref) async => MyKycStatus(
              memberStatus: 'pending_review',
              submission: KycSubmissionStatus(
                id: 'submission-1',
                status: 'needs_changes',
                decisionReason: 'Replace the blurry ID front.',
                documents: const [
                  KycDocumentReviewStatus(
                    type: 'id_front',
                    status: 'rejected',
                    rejectReason: 'Image is blurry.',
                  ),
                  KycDocumentReviewStatus(type: 'id_back', status: 'approved'),
                  KycDocumentReviewStatus(
                    type: 'liveness_selfie',
                    status: 'approved',
                  ),
                ],
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: UnderReviewScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Changes requested'), findsOneWidget);
    expect(find.textContaining('Replace the blurry ID front.'), findsOneWidget);
    expect(find.text('Image is blurry.'), findsOneWidget);
    expect(find.text('ID front'), findsOneWidget);
    expect(find.text('Approved'), findsNWidgets(2));
    expect(find.text('Fix and re-send'), findsOneWidget);
    final sendAgain = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Send again'),
    );
    expect(sendAgain.onPressed, isNull);
  });

  testWidgets('enables send again when no rejected documents remain', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith((ref) async => null),
          myKycStatusProvider.overrideWith(
            (ref) async => MyKycStatus(
              memberStatus: 'pending_review',
              submission: KycSubmissionStatus(
                id: 'submission-1',
                status: 'needs_changes',
                documents: const [
                  KycDocumentReviewStatus(type: 'id_front', status: 'approved'),
                  KycDocumentReviewStatus(type: 'id_back', status: 'approved'),
                  KycDocumentReviewStatus(
                    type: 'liveness_selfie',
                    status: 'approved',
                  ),
                ],
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: UnderReviewScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fix and re-send'), findsNothing);
    final sendAgain = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Send again'),
    );
    expect(sendAgain.onPressed, isNotNull);
  });
}
