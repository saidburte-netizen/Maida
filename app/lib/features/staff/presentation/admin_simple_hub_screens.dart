import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/features/courses/domain/course_models.dart';
import 'package:maida_sacco/features/courses/presentation/course_providers.dart';

class AdminCertificatesScreen extends StatelessWidget {
  const AdminCertificatesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Certificates')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Share purchase certificates: select an approved share purchase to generate a PDF certificate. (Coming in next patch.)',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class AdminCourseFilesScreen extends ConsumerStatefulWidget {
  const AdminCourseFilesScreen({super.key});

  @override
  ConsumerState<AdminCourseFilesScreen> createState() =>
      _AdminCourseFilesScreenState();
}

class _AdminCourseFilesScreenState
    extends ConsumerState<AdminCourseFilesScreen> {
  final Set<String> _busyCourseIds = <String>{};

  static const _allowedExtensions = <String>{
    'pdf',
    'ppt',
    'pptx',
    'doc',
    'docx',
  };

  static const _maxBytes = 25 * 1024 * 1024;

  String _mimeForName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.doc')) return 'application/msword';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (lower.endsWith('.ppt')) return 'application/vnd.ms-powerpoint';
    if (lower.endsWith('.pptx')) {
      return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    }
    return 'application/octet-stream';
  }

  Future<void> _upload(Course course) async {
    if (_busyCourseIds.contains(course.id)) return;
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: _allowedExtensions.toList(),
    );
    if (files.isEmpty || !mounted) return;
    final file = files.single;
    final name = file.name;
    final ext = name.split('.').last.toLowerCase();
    if (!_allowedExtensions.contains(ext)) {
      _showError('Only PDF, PPT, PPTX, DOC, and DOCX files are allowed.');
      return;
    }
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      _showError('Could not read the selected file.');
      return;
    }
    if (bytes.length > _maxBytes) {
      _showError('File is too large. Maximum size is 25 MB.');
      return;
    }

    setState(() => _busyCourseIds.add(course.id));
    try {
      final repo = ref.read(courseRepositoryProvider);
      final path = await repo.uploadCourseFile(
        courseId: course.id,
        fileName: name,
        bytes: bytes,
        mimeType: _mimeForName(name),
      );
      await repo.addCourseMaterial(
        courseId: course.id,
        title: name,
        filePath: path,
        mimeType: _mimeForName(name),
        sizeBytes: bytes.length,
      );
      ref.invalidate(courseMaterialsProvider(course.id));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Uploaded $name')));
      }
    } catch (error) {
      _showError(failureMessage(context, FailureMapper.from(error)));
    } finally {
      if (mounted) setState(() => _busyCourseIds.remove(course.id));
    }
  }

  Future<void> _delete(Course course, CourseMaterial material) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete file'),
        content: Text('Delete "${material.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busyCourseIds.add(course.id));
    try {
      final repo = ref.read(courseRepositoryProvider);
      await repo.removeCourseMaterial(material.id);
      await repo.deleteCourseFile(material.filePath);
      ref.invalidate(courseMaterialsProvider(course.id));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Deleted ${material.title}')));
      }
    } catch (error) {
      _showError(failureMessage(context, FailureMapper.from(error)));
    } finally {
      if (mounted) setState(() => _busyCourseIds.remove(course.id));
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(allCoursesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Course files')),
      body: courses.when(
        data: (items) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Upload course materials (PDF, PPT, PPTX, DOC, DOCX, max 25 MB). Members can open or download them.',
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final course in items)
              _CourseFilesCard(
                course: course,
                busy: _busyCourseIds.contains(course.id),
                onUpload: () => _upload(course),
                onDelete: (material) => _delete(course, material),
              ),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No courses yet. Create a course first.'),
              ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(failureMessage(context, FailureMapper.from(error))),
          ),
        ),
      ),
    );
  }
}

class _CourseFilesCard extends ConsumerWidget {
  const _CourseFilesCard({
    required this.course,
    required this.busy,
    required this.onUpload,
    required this.onDelete,
  });

  final Course course;
  final bool busy;
  final VoidCallback onUpload;
  final void Function(CourseMaterial material) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materials = ref.watch(courseMaterialsProvider(course.id));
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text(course.title),
        subtitle: Text(course.code),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: busy ? null : onUpload,
              icon: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file_outlined),
              label: const Text('Upload file'),
            ),
          ),
          const SizedBox(height: 8),
          materials.when(
            data: (items) {
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('No files yet.'),
                  ),
                );
              }
              return Column(
                children: [
                  for (final material in items)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(_iconFor(material)),
                      title: Text(material.title),
                      subtitle: Text(_subtitle(material)),
                      trailing: IconButton(
                        tooltip: 'Delete',
                        onPressed: busy ? null : () => onDelete(material),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(failureMessage(context, FailureMapper.from(error))),
            ),
          ),
        ],
      ),
    );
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

class AdminApprovalsKycScreen extends StatelessWidget {
  const AdminApprovalsKycScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Approvals / KYC')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Review KYC submissions and approvals. Admin-only.'),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push('/staff'),
            icon: const Icon(Icons.verified_user_outlined),
            label: const Text('Open KYC / approvals queue'),
          ),
        ],
      ),
    );
  }
}

class AdminStaffRolesScreen extends StatelessWidget {
  const AdminStaffRolesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Staff & roles')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Manage staff roles and multi-role assignments. Admin-only.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push('/staff'),
            icon: const Icon(Icons.groups_outlined),
            label: const Text('Open staff & roles management'),
          ),
        ],
      ),
    );
  }
}
