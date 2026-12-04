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
import 'package:maida_sacco/features/kyc/domain/kyc_models.dart';
import 'package:maida_sacco/features/kyc/presentation/kyc_providers.dart';
import 'package:maida_sacco/features/kyc/presentation/kyc_screen.dart';

class AdminKycScreen extends ConsumerStatefulWidget {
  const AdminKycScreen({super.key});

  @override
  ConsumerState<AdminKycScreen> createState() => _AdminKycScreenState();
}

class _AdminKycScreenState extends ConsumerState<AdminKycScreen> {
  static const _statuses = ['pending', 'approved', 'rejected'];
  String _status = 'pending';
  String? _busyId;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final queue = ref.watch(kycQueueForStatusProvider(_status));
    final offline = ref.watch(isOfflineProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.kycReviews)),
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
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  for (final status in _statuses) ...[
                    ChoiceChip(
                      label: Text(kycStatusLabel(context, status)),
                      selected: _status == status,
                      onSelected: (_) => setState(() => _status = status),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Expanded(
              child: queue.when(
                data: (items) => RefreshIndicator(
                  onRefresh: () async => ref.invalidate(
                    kycQueueForStatusProvider(_status),
                  ),
                  child: items.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 60),
                            const Icon(Icons.inbox_outlined, size: 56),
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.kycQueueEmpty,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) => _QueueCard(
                            item: items[index],
                            busy: _busyId == items[index].documentId,
                            offline: offline,
                            onView: () => _view(items[index]),
                            onApprove: () => _review(
                              items[index],
                              'approved',
                              null,
                            ),
                            onReject: () => _reject(items[index]),
                          ),
                        ),
                ),
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(
                    kycQueueForStatusProvider(_status),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _view(KycQueueItem item) async {
    setState(() {
      _busyId = item.documentId;
      _error = null;
    });
    try {
      final url = await ref
          .read(kycRepositoryProvider)
          .signedUrl(item.documentId);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.memberNo} · ${item.fullName}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: InteractiveViewer(
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(context.l10n.photoUnavailable),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() => _error = failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _reject(KycQueueItem item) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.rejectDocument),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: context.l10n.reason,
            hintText: context.l10n.noteHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(context.l10n.reject),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.isEmpty) return;
    await _review(item, 'rejected', reason);
  }

  Future<void> _review(
    KycQueueItem item,
    String decision,
    String? note,
  ) async {
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() {
      _busyId = item.documentId;
      _error = null;
    });
    try {
      await ref
          .read(kycRepositoryProvider)
          .review(documentId: item.documentId, decision: decision, note: note);
      ref
        ..invalidate(kycQueueForStatusProvider('pending'))
        ..invalidate(kycQueueForStatusProvider('approved'))
        ..invalidate(kycQueueForStatusProvider('rejected'));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              decision == 'approved'
                  ? context.l10n.kycApproved
                  : context.l10n.kycRejected,
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }
}

class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.item,
    required this.busy,
    required this.offline,
    required this.onView,
    required this.onApprove,
    required this.onReject,
  });

  final KycQueueItem item;
  final bool busy;
  final bool offline;
  final VoidCallback onView;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.navy.withValues(alpha: 0.1),
                  foregroundColor: AppColors.navy,
                  child: const Icon(Icons.person_outline),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.fullName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        [
                          item.memberNo,
                          if (item.phone != null) item.phone!,
                        ].join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(kycDocumentLabel(context, item.docType)),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              [
                kycStatusLabel(context, item.status),
                if (item.createdAt != null)
                  AddisTime.format(item.createdAt!),
              ].join(' · '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : onView,
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(context.l10n.viewDocument),
                ),
                if (item.status == 'pending')
                  FilledButton.icon(
                    onPressed: busy || offline ? null : onApprove,
                    icon: const Icon(Icons.check),
                    label: Text(context.l10n.approve),
                  ),
                if (item.status == 'pending')
                  TextButton.icon(
                    onPressed: busy || offline ? null : onReject,
                    icon: const Icon(Icons.close),
                    label: Text(context.l10n.reject),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
