import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/core/utils/image_compressor.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/registration/domain/kyc_registration_draft.dart';
import 'package:maida_sacco/features/registration/domain/kyc_submission_status.dart';
import 'package:maida_sacco/features/registration/presentation/registration_providers.dart';

class UnderReviewScreen extends ConsumerStatefulWidget {
  const UnderReviewScreen({super.key});

  @override
  ConsumerState<UnderReviewScreen> createState() => _UnderReviewScreenState();
}

class _UnderReviewScreenState extends ConsumerState<UnderReviewScreen> {
  Timer? _pollTimer;
  bool _busy = false;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) ref.invalidate(myKycStatusProvider);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(profileProvider)
      ..invalidate(myKycStatusProvider);
  }

  Future<void> _replaceDocument(
    KycDocumentReviewStatus document,
    String submissionId,
  ) async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null || _busy) return;
    final type = KycDocumentType.values
        .where((value) => value.value == document.type)
        .firstOrNull;
    if (type == null) return;

    final source = type == KycDocumentType.livenessSelfie
        ? ImageSource.camera
        : await showModalBottomSheet<ImageSource>(
            context: context,
            showDragHandle: true,
            builder: (context) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.photo_camera_outlined),
                    title: Text(context.l10n.chooseCamera),
                    onTap: () => Navigator.of(context).pop(ImageSource.camera),
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: Text(context.l10n.chooseGallery),
                    onTap: () => Navigator.of(context).pop(ImageSource.gallery),
                  ),
                ],
              ),
            ),
          );
    if (source == null || !mounted) return;

    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      preferredCameraDevice: type == KycDocumentType.livenessSelfie
          ? CameraDevice.front
          : CameraDevice.rear,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      final bytes = await IdPhotoCompressor.compress(
        await picked.readAsBytes(),
      );
      await ref
          .read(registrationRepositoryProvider)
          .uploadKycDocument(
            userId: user.id,
            submissionId: submissionId,
            documentType: type,
            documentId: Idempotency.next(),
            bytes: bytes,
            livenessMetadata: type == KycDocumentType.livenessSelfie
                ? {
                    'captured_at': DateTime.now().toUtc().toIso8601String(),
                    'challenge': 'selfie',
                  }
                : null,
          );
      if (mounted) {
        ref.invalidate(myKycStatusProvider);
      }
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _actionError = failureMessage(context, FailureMapper.from(error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resubmit(String submissionId) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await ref
          .read(registrationRepositoryProvider)
          .resubmitRegistration(
            submissionId: submissionId,
            idempotencyKey: Idempotency.next(),
          );
      if (mounted) ref.invalidate(myKycStatusProvider);
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _actionError = failureMessage(context, FailureMapper.from(error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final kycStatus = ref.watch(myKycStatusProvider);
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Text(context.l10n.underReviewTitle),
      ),
      body: BrandedPageBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 32),
                const Icon(
                  Icons.hourglass_top_rounded,
                  size: 72,
                  color: AppColors.darkGold,
                ),
                const SizedBox(height: 20),
                Text(
                  context.l10n.underReviewTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  context.l10n.underReviewBody,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: AppColors.slate),
                ),
                const SizedBox(height: 24),
                profile.when(
                  data: (value) => Card(
                    child: Column(
                      children: [
                        if (value != null) ...[
                          ListTile(
                            leading: const Icon(
                              Icons.confirmation_number_outlined,
                            ),
                            title: Text(context.l10n.memberNoLabel),
                            trailing: Text(value.memberNo),
                          ),
                          ListTile(
                            leading: const Icon(Icons.person_outline),
                            title: Text(context.l10n.fullName),
                            trailing: Text(value.fullName),
                          ),
                          ListTile(
                            leading: const Icon(Icons.verified_user_outlined),
                            title: Text(context.l10n.statusLabel),
                            trailing: Text(_statusLabel(context, value.status)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Text(
                    context.l10n.loadFailed,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
                  ),
                ),
                const SizedBox(height: 16),
                _kycStatusCard(context, kycStatus),
                if (_actionError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _actionError!,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
                  ),
                ],
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _refresh,
                  icon: const Icon(Icons.refresh),
                  label: Text(context.l10n.refreshStatus),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kycStatusCard(BuildContext context, AsyncValue<MyKycStatus> status) {
    return status.when(
      data: (myStatus) {
        final submission = myStatus.submission;
        if (submission == null) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(context.l10n.kycStatusUnavailable),
            ),
          );
        }
        final statusLabel = _kycStatusLabel(context, submission.status);
        final decisionReason = submission.decisionReason;
        final documentByType = {
          for (final document in submission.latestDocuments)
            document.type: document,
        };
        final canResubmit =
            submission.status == 'needs_changes' &&
            submission.latestDocuments.isNotEmpty &&
            submission.latestDocuments.every(
              (document) => document.status != 'rejected',
            );
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n.kycReviewTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                _timelineRow(
                  context,
                  icon: Icons.check_circle_outline,
                  label: context.l10n.kycSubmitted,
                  value: submission.submittedAt == null
                      ? null
                      : _formatDate(context, submission.submittedAt!),
                ),
                _timelineRow(
                  context,
                  icon: switch (submission.status) {
                    'submitted' || 'in_review' => Icons.radio_button_checked,
                    'approved' || 'rejected' => Icons.check_circle_outline,
                    _ => Icons.circle_outlined,
                  },
                  label: statusLabel,
                  value: submission.decidedAt == null
                      ? null
                      : _formatDate(context, submission.decidedAt!),
                ),
                if (decisionReason != null && decisionReason.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${context.l10n.reason}: $decisionReason',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.slate),
                  ),
                ],
                const Divider(height: 24),
                for (final (type, title) in [
                  ('id_front', context.l10n.idFront),
                  ('id_back', context.l10n.idBack),
                  ('liveness_selfie', context.l10n.livenessSelfie),
                ])
                  if (documentByType[type] case final document?) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(title),
                      trailing: Chip(
                        label: Text(
                          _kycDocumentStatusLabel(context, document.status),
                        ),
                      ),
                      subtitle: _reasonText(document.rejectReason),
                    ),
                    if (submission.status == 'needs_changes' &&
                        document.status == 'rejected')
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _replaceDocument(document, submission.id),
                          icon: const Icon(Icons.upload_file_outlined),
                          label: const Text('Fix and re-send'),
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
                if (submission.status == 'needs_changes') ...[
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: canResubmit && !_busy
                        ? () => _resubmit(submission.id)
                        : null,
                    child: const Text('Send again'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (error, stackTrace) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            context.l10n.loadFailed,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
          ),
        ),
      ),
    );
  }

  Widget _timelineRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? value,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.darkGold),
      title: Text(label),
      subtitle: value == null ? null : Text(value),
    );
  }

  String _formatDate(BuildContext context, DateTime value) {
    return DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).add_jm().format(value.toLocal());
  }

  Widget? _reasonText(String? reason) {
    if (reason == null || reason.isEmpty) return null;
    return Text(reason);
  }

  String _kycStatusLabel(BuildContext context, String status) {
    return switch (status) {
      'submitted' => context.l10n.underReviewTitle,
      'in_review' => context.l10n.kycInReview,
      'needs_changes' => context.l10n.kycNeedsChanges,
      'approved' => context.l10n.approvedStatus,
      'rejected' => context.l10n.rejectedStatus,
      'withdrawn' => context.l10n.statusUnknown,
      _ => context.l10n.pendingStatus,
    };
  }

  String _kycDocumentStatusLabel(BuildContext context, String status) {
    return switch (status) {
      'approved' => context.l10n.approvedStatus,
      'rejected' => context.l10n.rejectedStatus,
      _ => context.l10n.pendingStatus,
    };
  }

  static String _statusLabel(BuildContext context, MemberStatus status) {
    return switch (status) {
      MemberStatus.draft => context.l10n.profileTitle,
      MemberStatus.pendingReview => context.l10n.underReviewTitle,
      MemberStatus.needsChanges => context.l10n.kycNeedsChanges,
      MemberStatus.verified => context.l10n.approvedStatus,
      MemberStatus.rejected => context.l10n.rejectedStatus,
      MemberStatus.suspended => context.l10n.accountSuspended,
      MemberStatus.unknown => context.l10n.statusUnknown,
    };
  }
}
