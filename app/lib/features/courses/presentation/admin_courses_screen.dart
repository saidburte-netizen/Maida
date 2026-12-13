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
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/courses/domain/course_models.dart';
import 'package:maida_sacco/features/courses/presentation/course_providers.dart';
import 'package:maida_sacco/features/courses/presentation/courses_screen.dart';

class AdminCoursesScreen extends ConsumerStatefulWidget {
  const AdminCoursesScreen({super.key});

  @override
  ConsumerState<AdminCoursesScreen> createState() => _AdminCoursesScreenState();
}

class _AdminCoursesScreenState extends ConsumerState<AdminCoursesScreen> {
  String? _busyId;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null || !profile.canSecretary) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.courseManagement)),
        body: Center(child: Text(context.l10n.accessDenied)),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.courseManagement),
          bottom: TabBar(
            tabs: [
              Tab(text: context.l10n.courseCatalog),
              Tab(text: context.l10n.enrollments),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _busyId == null ? _addCourse : null,
          icon: const Icon(Icons.add),
          label: Text(context.l10n.newCourse),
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
                    _CourseCatalog(
                      busyId: _busyId,
                      onAddOffering: _addOffering,
                      onArchive: (course) => _setStatus(course, 'archived'),
                      onPublish: (course) => _setStatus(course, 'published'),
                    ),
                    _EnrollmentQueue(
                      busyId: _busyId,
                      onDecide: _decide,
                      onComplete: _complete,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addCourse() async {
    final result = await showDialog<_CourseFormResult>(
      context: context,
      builder: (context) => const _CourseFormDialog(),
    );
    if (result == null) return;
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() => _busyId = 'new-course');
    try {
      final course = await ref
          .read(courseRepositoryProvider)
          .saveCourse(
            code: result.code,
            title: result.title,
            titleAm: result.titleAm,
            titleOm: result.titleOm,
            summary: result.summary,
            description: result.description,
            category: result.category,
          );
      if (result.publish) {
        await ref
            .read(courseRepositoryProvider)
            .setCourseStatus(course.id, 'published');
      }
      if (result.offeringTitle != null && result.offeringTitle!.isNotEmpty) {
        await ref
            .read(courseRepositoryProvider)
            .saveOffering(
              courseId: course.id,
              title: result.offeringTitle!,
              capacity: result.offeringCapacity,
            );
      }
      ref.invalidate(allCoursesProvider);
      ref.invalidate(coursesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.publish
                  ? '${context.l10n.courseSaved} (visible to users)'
                  : context.l10n.courseSaved,
            ),
          ),
        );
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

  Future<void> _addOffering(Course course) async {
    final result = await showDialog<_OfferingFormResult>(
      context: context,
      builder: (context) => const _OfferingFormDialog(),
    );
    if (result == null) return;
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() => _busyId = course.id);
    try {
      await ref
          .read(courseRepositoryProvider)
          .saveOffering(
            courseId: course.id,
            title: result.title,
            startsOn: result.startsOn,
            endsOn: result.endsOn,
            capacity: result.capacity,
          );
      ref.invalidate(allCoursesProvider);
      ref.invalidate(coursesProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.offeringSaved)));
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

  Future<void> _setStatus(Course course, String status) async {
    final confirmed = await _confirm(
      context,
      status == 'archived'
          ? context.l10n.archiveCourse
          : context.l10n.publishCourse,
    );
    if (!confirmed) return;
    setState(() => _busyId = course.id);
    try {
      await ref
          .read(courseRepositoryProvider)
          .setCourseStatus(course.id, status);
      ref.invalidate(allCoursesProvider);
      ref.invalidate(coursesProvider);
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

  Future<void> _decide(AdminEnrollment item, String decision) async {
    setState(() => _busyId = item.id);
    try {
      await ref
          .read(courseRepositoryProvider)
          .decideEnrollment(enrollmentId: item.id, decision: decision);
      ref.invalidate(adminEnrollmentsProvider(null));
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

  Future<void> _complete(AdminEnrollment item) async {
    final note = await showDialog<String>(
      context: context,
      builder: (context) => const _NoteDialog(),
    );
    if (note == null) return;
    setState(() => _busyId = item.id);
    try {
      await ref
          .read(courseRepositoryProvider)
          .completeEnrollment(enrollmentId: item.id, note: note);
      ref.invalidate(adminEnrollmentsProvider(null));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.certificateIssued)));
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

  static Future<bool> _confirm(BuildContext context, String title) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(context.l10n.confirmTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.confirm),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

class _CourseCatalog extends ConsumerWidget {
  const _CourseCatalog({
    required this.busyId,
    required this.onAddOffering,
    required this.onArchive,
    required this.onPublish,
  });

  final String? busyId;
  final Future<void> Function(Course) onAddOffering;
  final Future<void> Function(Course) onArchive;
  final Future<void> Function(Course) onPublish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(allCoursesProvider);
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
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final course = items[index];
                  return Card(
                    child: ExpansionTile(
                      title: Text(course.title),
                      subtitle: Text(
                        '${course.code} · ${courseCategoryLabel(context, course.category)}${course.status != null ? ' · ${course.status}' : ''}',
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (course.summary != null) Text(course.summary!),
                        const SizedBox(height: 8),
                        if (course.offerings.isEmpty)
                          Text(
                            context.l10n.noCourseOfferings,
                            style: Theme.of(context).textTheme.bodySmall,
                          )
                        else
                          for (final offering in course.offerings)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.event_outlined),
                              title: Text(offering.title),
                              subtitle: Text(
                                [
                                  if (offering.startsOn != null)
                                    AddisTime.format(offering.startsOn!),
                                  context.l10n.courseSeats(
                                    offering.seatsTaken,
                                    offering.capacity ?? 0,
                                  ),
                                ].join(' · '),
                              ),
                            ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (course.status != 'published')
                              FilledButton.tonalIcon(
                                onPressed: busyId == null
                                    ? () => onPublish(course)
                                    : null,
                                icon: const Icon(Icons.publish_outlined),
                                label: Text(context.l10n.publishCourse),
                              ),
                            OutlinedButton.icon(
                              onPressed: busyId == null
                                  ? () => onAddOffering(course)
                                  : null,
                              icon: const Icon(Icons.event_available),
                              label: Text(context.l10n.addOffering),
                            ),
                            TextButton.icon(
                              onPressed: busyId == null
                                  ? () => onArchive(course)
                                  : null,
                              icon: const Icon(Icons.archive_outlined),
                              label: Text(context.l10n.archiveCourse),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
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

class _EnrollmentQueue extends ConsumerStatefulWidget {
  const _EnrollmentQueue({
    required this.busyId,
    required this.onDecide,
    required this.onComplete,
  });

  final String? busyId;
  final Future<void> Function(AdminEnrollment, String) onDecide;
  final Future<void> Function(AdminEnrollment) onComplete;

  @override
  ConsumerState<_EnrollmentQueue> createState() => _EnrollmentQueueState();
}

class _EnrollmentQueueState extends ConsumerState<_EnrollmentQueue> {
  static const _filters = ['applied', 'approved', 'completed', 'rejected'];
  String _filter = 'applied';

  @override
  Widget build(BuildContext context) {
    final enrollments = ref.watch(adminEnrollmentsProvider(_filter));
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              for (final status in _filters) ...[
                ChoiceChip(
                  label: Text(courseStatusLabel(context, status)),
                  selected: _filter == status,
                  onSelected: (_) => setState(() => _filter = status),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        Expanded(
          child: enrollments.when(
            data: (items) => RefreshIndicator(
              onRefresh: () async =>
                  ref.invalidate(adminEnrollmentsProvider(_filter)),
              child: items.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 60),
                        const Icon(Icons.inbox_outlined, size: 56),
                        const SizedBox(height: 12),
                        Text(
                          context.l10n.noEnrollments,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final busy = widget.busyId == item.id;
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.navy.withValues(
                                alpha: 0.1,
                              ),
                              foregroundColor: AppColors.navy,
                              child: const Icon(Icons.person_outline),
                            ),
                            title: Text(item.fullName),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item.courseTitle} · ${item.offeringTitle}',
                                ),
                                Text(
                                  '${item.memberNo} · ${courseStatusLabel(context, item.status)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            trailing: Wrap(
                              spacing: 4,
                              children: [
                                if (item.status == 'applied')
                                  IconButton(
                                    tooltip: context.l10n.approve,
                                    onPressed: busy
                                        ? null
                                        : () =>
                                              widget.onDecide(item, 'approved'),
                                    icon: const Icon(Icons.check),
                                  ),
                                if (item.status == 'applied')
                                  IconButton(
                                    tooltip: context.l10n.reject,
                                    onPressed: busy
                                        ? null
                                        : () =>
                                              widget.onDecide(item, 'rejected'),
                                    icon: const Icon(Icons.close),
                                  ),
                                if (item.status == 'approved')
                                  IconButton(
                                    tooltip: context.l10n.completeCourse,
                                    onPressed: busy
                                        ? null
                                        : () => widget.onComplete(item),
                                    icon: const Icon(
                                      Icons.workspace_premium_outlined,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () => ref.invalidate(adminEnrollmentsProvider(_filter)),
            ),
          ),
        ),
      ],
    );
  }
}

class _CourseFormResult {
  const _CourseFormResult({
    required this.code,
    required this.title,
    required this.category,
    required this.publish,
    this.titleAm,
    this.titleOm,
    this.summary,
    this.description,
    this.offeringTitle,
    this.offeringCapacity,
  });

  final String code;
  final String title;
  final String category;
  final bool publish;
  final String? titleAm;
  final String? titleOm;
  final String? summary;
  final String? description;
  final String? offeringTitle;
  final int? offeringCapacity;
}

class _CourseFormDialog extends StatefulWidget {
  const _CourseFormDialog();

  @override
  State<_CourseFormDialog> createState() => _CourseFormDialogState();
}

class _CourseFormDialogState extends State<_CourseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _title = TextEditingController();
  final _titleAm = TextEditingController();
  final _titleOm = TextEditingController();
  final _summary = TextEditingController();
  final _description = TextEditingController();
  final _offeringTitle = TextEditingController(text: 'Main session');
  final _offeringCapacity = TextEditingController();
  String _category = 'general';
  bool _publish = true;

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
    _titleAm.dispose();
    _titleOm.dispose();
    _summary.dispose();
    _description.dispose();
    _offeringTitle.dispose();
    _offeringCapacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.newCourse),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _code,
                  decoration: InputDecoration(
                    labelText: context.l10n.courseCode,
                    hintText: 'financial-basics',
                  ),
                  validator: (value) =>
                      RegExp(
                        r'^[a-z0-9][a-z0-9-]{1,40}$',
                      ).hasMatch(value?.trim() ?? '')
                      ? null
                      : context.l10n.validationError,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _title,
                  decoration: InputDecoration(
                    labelText: context.l10n.courseTitle,
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? context.l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleAm,
                  decoration: InputDecoration(
                    labelText: context.l10n.courseTitleAm,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleOm,
                  decoration: InputDecoration(
                    labelText: context.l10n.courseTitleOm,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: InputDecoration(labelText: context.l10n.category),
                  items: const [
                    DropdownMenuItem(
                      value: 'entrepreneurship',
                      child: Text('entrepreneurship'),
                    ),
                    DropdownMenuItem(
                      value: 'financial_literacy',
                      child: Text('financial_literacy'),
                    ),
                    DropdownMenuItem(
                      value: 'cooperative',
                      child: Text('cooperative'),
                    ),
                    DropdownMenuItem(value: 'general', child: Text('general')),
                  ],
                  onChanged: (value) =>
                      setState(() => _category = value ?? 'general'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _summary,
                  decoration: InputDecoration(
                    labelText: context.l10n.courseSummary,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _description,
                  minLines: 3,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: context.l10n.courseDescription,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _publish,
                  onChanged: (value) => setState(() => _publish = value),
                  title: Text(context.l10n.publishCourse),
                ),
                const Divider(height: 24),
                Text(
                  'First offering (makes course visible to members)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _offeringTitle,
                  decoration: const InputDecoration(
                    labelText: 'Offering title',
                    hintText: 'Main session',
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _offeringCapacity,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Capacity (optional)',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            final cap = int.tryParse(_offeringCapacity.text.trim());
            Navigator.of(context).pop(
              _CourseFormResult(
                code: _code.text.trim(),
                title: _title.text.trim(),
                titleAm: _blankToNull(_titleAm.text),
                titleOm: _blankToNull(_titleOm.text),
                summary: _blankToNull(_summary.text),
                description: _blankToNull(_description.text),
                category: _category,
                publish: _publish,
                offeringTitle: _blankToNull(_offeringTitle.text),
                offeringCapacity: cap,
              ),
            );
          },
          child: Text(context.l10n.save),
        ),
      ],
    );
  }

  static String? _blankToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _OfferingFormResult {
  const _OfferingFormResult({
    required this.title,
    this.startsOn,
    this.endsOn,
    this.capacity,
  });

  final String title;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final int? capacity;
}

class _OfferingFormDialog extends StatefulWidget {
  const _OfferingFormDialog();

  @override
  State<_OfferingFormDialog> createState() => _OfferingFormDialogState();
}

class _OfferingFormDialogState extends State<_OfferingFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _capacity = TextEditingController();
  DateTime? _startsOn;
  DateTime? _endsOn;

  @override
  void dispose() {
    _title.dispose();
    _capacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.addOffering),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                decoration: InputDecoration(
                  labelText: context.l10n.offeringTitle,
                ),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? context.l10n.requiredField
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _capacity,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: context.l10n.capacity),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: Text(
                  _startsOn == null
                      ? context.l10n.startDate
                      : AddisTime.format(_startsOn!),
                ),
                onTap: () => _pickDate(start: true),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text(
                  _endsOn == null
                      ? context.l10n.endDate
                      : AddisTime.format(_endsOn!),
                ),
                onTap: () => _pickDate(start: false),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(
              _OfferingFormResult(
                title: _title.text.trim(),
                startsOn: _startsOn,
                endsOn: _endsOn,
                capacity: int.tryParse(_capacity.text.trim()),
              ),
            );
          },
          child: Text(context.l10n.save),
        ),
      ],
    );
  }

  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? _startsOn ?? now : _endsOn ?? _startsOn ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _startsOn = picked;
      } else {
        _endsOn = picked;
      }
    });
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog();

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.completeCourse),
      content: TextField(
        controller: _note,
        minLines: 2,
        maxLines: 4,
        decoration: InputDecoration(labelText: context.l10n.noteHint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_note.text.trim()),
          child: Text(context.l10n.confirm),
        ),
      ],
    );
  }
}
