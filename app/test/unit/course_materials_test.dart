import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/features/courses/domain/course_models.dart';
import 'package:maida_sacco/features/courses/presentation/course_providers.dart';
import 'package:maida_sacco/features/courses/presentation/courses_screen.dart';

void main() {
  test('CourseMaterial.fromJson parses fields', () {
    final material = CourseMaterial.fromJson(const {
      'id': 'm1',
      'course_id': 'c1',
      'title': 'Guide.pdf',
      'file_path': 'c1/u_Guide.pdf',
      'mime_type': 'application/pdf',
      'size_bytes': 2048,
      'created_at': '2026-01-01T00:00:00Z',
    });
    expect(material.id, 'm1');
    expect(material.title, 'Guide.pdf');
    expect(material.filePath, 'c1/u_Guide.pdf');
    expect(material.mimeType, 'application/pdf');
    expect(material.sizeBytes, 2048);
  });

  testWidgets('member course card shows downloadable materials', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          coursesProvider.overrideWith(
            (ref) async => const [
              Course(
                id: 'c1',
                code: 'FIN-1',
                title: 'Finance basics',
                category: 'financial_literacy',
                summary: 'Intro',
                offerings: [],
              ),
            ],
          ),
          myEnrollmentsProvider.overrideWith((ref) async => const []),
          courseMaterialsProvider.overrideWith(
            (ref, courseId) async => const [
              CourseMaterial(
                id: 'm1',
                courseId: 'c1',
                title: 'Guide.pdf',
                filePath: 'c1/u_Guide.pdf',
                mimeType: 'application/pdf',
                sizeBytes: 1048576,
              ),
            ],
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CoursesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Finance basics'));
    await tester.pumpAndSettle();

    expect(find.text('Guide.pdf'), findsOneWidget);
    expect(find.textContaining('PDF'), findsWidgets);
    expect(find.textContaining('1.0 MB'), findsOneWidget);
    expect(find.byIcon(Icons.open_in_new), findsOneWidget);
  });
}
