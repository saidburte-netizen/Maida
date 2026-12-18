import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/courses/domain/course_models.dart';
import 'package:maida_sacco/features/courses/presentation/course_providers.dart';
import 'package:url_launcher/url_launcher.dart';

class CoursesScreen extends ConsumerStatefulWidget {
  const CoursesScreen({super.key});

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  String? _busyId;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final offline = ref.watch(isOfflineProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.coursesTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: context.l10n.courseCatalog),
              Tab(text: context.l10n.myCourses),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              const OfflineBanner(),
              if (_error != null)
                MaterialBanner(
                  content: Text(_error!),
                  actions: [
                    TextButton(
                      onPressed: () => setState(() => _error = null),
                      child: Text(context.l10n.done),
                    ),
                  ],
                ),
              Expanded(
                child: TabBarView(
                  children: [
                    _CatalogTab(
                      busyId: _busyId,
                      offline: offline,
                      onApply: _apply,
                    ),
                    _MyLearningTab(busyId: _busyId, onWithdraw: _withdraw),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _apply(CourseOffering offering) async {
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() {
      _busyId = offering.id;
      _error = null;
    });
    try {
      await ref.read(courseRepositoryProvider).apply(offering.id);
      ref
        ..invalidate(coursesProvider)
        ..invalidate(myEnrollmentsProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.courseApplied)));
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = failureMessage(context, FailureMapper.from(error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _withdraw(Enrollment enrollment) async {
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() {
      _busyId = enrollment.id;
      _error = null;
    });
    try {
      await ref.read(courseRepositoryProvider).withdraw(enrollment.id);
      ref
        ..invalidate(coursesProvider)
        ..invalidate(myEnrollmentsProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.courseWithdrawn)));
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = failureMessage(context, FailureMapper.from(error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }
}

class _CatalogTab extends ConsumerWidget {
  const _CatalogTab({
    required this.busyId,
    required this.offline,
    required this.onApply,
  });

  final String? busyId;
  final bool offline;
  final Future<void> Function(CourseOffering) onApply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(coursesProvider);
    return courses.when(
      data: (items) => RefreshIndicator(
        onRefresh: () async => ref.invalidate(coursesProvider),
        child: items.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 60),
                  const Icon(Icons.school_outlined, size: 56),
                  const SizedBox(height: 12),
                  Text(context.l10n.noCourses, textAlign: TextAlign.center),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) => _CourseCard(
                  course: items[index],
                  busyId: busyId,
                  offline: offline,
                  onApply: onApply,
                ),
              ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorView(
        error: error,
        onRetry: () => ref.invalidate(coursesProvider),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.busyId,
    required this.offline,
    required this.onApply,
  });

  final Course course;
  final String? busyId;
  final bool offline;
  final Future<void> Function(CourseOffering) onApply;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.navy.withValues(alpha: 0.1),
          foregroundColor: AppColors.navy,
          child: const Icon(Icons.menu_book_outlined),
        ),
        title: Text(course.title),
        subtitle: Text(
          [
            courseCategoryLabel(context, course.category),
            if (course.summary != null) course.summary!,
          ].join(' · '),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (course.description != null) ...[
            Text(course.description!),
            const SizedBox(height: 12),
          ],
          if (course.offerings.isEmpty)
            Text(
              context.l10n.noCourseOfferings,
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            for (final offering in course.offerings)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: const Color(0xFFF7F9FD),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offering.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (offering.startsOn != null)
                            AddisTime.format(offering.startsOn!),
                          if (offering.capacity != null)
                            context.l10n.courseSeats(
                              offering.seatsTaken,
                              offering.capacity!,
                            ),
                        ].join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (offering.myStatus != null)
                            Chip(
                              label: Text(
                                courseStatusLabel(context, offering.myStatus!),
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          const Spacer(),
                          FilledButton.tonal(
                            onPressed:
                                busyId != null ||
                                    offline ||
                                    !offering.canApply ||
                                    offering.isFull
                                ? null
                                : () => onApply(offering),
                            child: busyId == offering.id
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    offering.isFull
                                        ? context.l10n.courseFull
                                        : context.l10n.courseApply,
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 12),
          _CourseMaterialsSection(courseId: course.id),
        ],
      ),
    );
  }
}

class _CourseMaterialsSection extends ConsumerWidget {
  const _CourseMaterialsSection({required this.courseId});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materials = ref.watch(courseMaterialsProvider(courseId));
    return materials.when(
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Files', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            for (final material in items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(_iconFor(material)),
                title: Text(material.title),
                subtitle: Text(_subtitle(material)),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _open(context, ref, material),
              ),
          ],
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  static Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    CourseMaterial material,
  ) async {
    try {
      final url = await ref
          .read(courseRepositoryProvider)
          .createCourseFileSignedUrl(material.filePath);
      final uri = Uri.parse(url);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not open file.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failureMessage(context, FailureMapper.from(error))),
          ),
        );
      }
    }
  }

  static IconData _iconFor(CourseMaterial material) {
    final name = material.title.toLowerCase();
    final mime = (material.mimeType ?? '').toLowerCase();
    if (mime.contains('pdf') || name.endsWith('.pdf')) {
      return Icons.picture_as_pdf_outlined;
    }
    if (mime.contains('presentation') ||
        name.endsWith('.ppt') ||
        name.endsWith('.pptx')) {
      return Icons.slideshow_outlined;
    }
    if (mime.contains('word') ||
        name.endsWith('.doc') ||
        name.endsWith('.docx')) {
      return Icons.description_outlined;
    }
    return Icons.insert_drive_file_outlined;
  }

  static String _subtitle(CourseMaterial material) {
    final size = material.sizeBytes;
    final type = material.title.split('.').last.toUpperCase();
    if (size == null) return type;
    final mb = size / (1024 * 1024);
    final sizeLabel = mb >= 1
        ? '${mb.toStringAsFixed(1)} MB'
        : '${(size / 1024).toStringAsFixed(0)} KB';
    return '$type • $sizeLabel';
  }
}

class _MyLearningTab extends ConsumerWidget {
  const _MyLearningTab({required this.busyId, required this.onWithdraw});

  final String? busyId;
  final Future<void> Function(Enrollment) onWithdraw;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollments = ref.watch(myEnrollmentsProvider);
    return enrollments.when(
      data: (items) => RefreshIndicator(
        onRefresh: () async => ref.invalidate(myEnrollmentsProvider),
        child: items.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 60),
                  const Icon(Icons.workspace_premium_outlined, size: 56),
                  const SizedBox(height: 12),
                  Text(context.l10n.noEnrollments, textAlign: TextAlign.center),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final enrollment = items[index];
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        enrollment.status == 'completed'
                            ? Icons.workspace_premium
                            : Icons.book_outlined,
                        color: enrollment.status == 'completed'
                            ? AppColors.gold
                            : AppColors.navy,
                      ),
                      title: Text(enrollment.courseTitle),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(enrollment.offeringTitle),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Chip(
                                label: Text(
                                  courseStatusLabel(context, enrollment.status),
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              if (enrollment.certificateNo != null)
                                Text(
                                  context.l10n.courseCertificate(
                                    enrollment.certificateNo!,
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.navy,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                          if (enrollment.decisionNote != null) ...[
                            const SizedBox(height: 4),
                            Text(enrollment.decisionNote!),
                          ],
                        ],
                      ),
                      trailing: enrollment.canWithdraw
                          ? TextButton(
                              onPressed: busyId != null
                                  ? null
                                  : () => onWithdraw(enrollment),
                              child: busyId == enrollment.id
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(context.l10n.courseWithdraw),
                            )
                          : null,
                    ),
                  );
                },
              ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorView(
        error: error,
        onRetry: () => ref.invalidate(myEnrollmentsProvider),
      ),
    );
  }
}

String courseCategoryLabel(BuildContext context, String category) {
  return switch (category) {
    'entrepreneurship' => context.l10n.courseCategoryEntrepreneurship,
    'financial_literacy' => context.l10n.courseCategoryFinancial,
    'cooperative' => context.l10n.courseCategoryCooperative,
    _ => context.l10n.courseCategoryGeneral,
  };
}

String courseStatusLabel(BuildContext context, String status) {
  return switch (status) {
    'applied' => context.l10n.courseStatusApplied,
    'approved' => context.l10n.courseStatusApproved,
    'completed' => context.l10n.courseStatusCompleted,
    'rejected' => context.l10n.courseStatusRejected,
    'withdrawn' => context.l10n.courseStatusWithdrawn,
    _ => status,
  };
}
