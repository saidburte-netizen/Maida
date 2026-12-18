import 'package:flutter/material.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/domain/staff_repository.dart';
import 'package:maida_sacco/features/staff/presentation/widgets/confirmation_sheet.dart';

class KycSubmissionReviewDialog extends StatefulWidget {
  const KycSubmissionReviewDialog({
    required this.repository,
    required this.submissionId,
    required this.onChanged,
    super.key,
  });

  final StaffRepository repository;
  final String submissionId;
  final VoidCallback onChanged;

  @override
  State<KycSubmissionReviewDialog> createState() =>
      _KycSubmissionReviewDialogState();
}

class _KycSubmissionReviewDialogState extends State<KycSubmissionReviewDialog> {
  late Future<KycReviewDetail> _detail;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _detail = widget.repository.getKycSubmissionDetail(widget.submissionId);
  }

  Future<void> _reload() async {
    setState(() {
      _detail = widget.repository.getKycSubmissionDetail(widget.submissionId);
    });
    await _detail;
  }

  Future<String?> _reason() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.reason),
        content: TextField(
          controller: controller,
          maxLines: 3,
          maxLength: 2000,
          decoration: InputDecoration(labelText: context.l10n.reasonHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) Navigator.pop(context, text);
            },
            child: Text(context.l10n.confirm),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _reviewDocument(
    KycReviewDocument document,
    String decision,
  ) async {
    final reason = decision == 'rejected' ? await _reason() : null;
    if (decision == 'rejected' && reason == null || !mounted) return;
    final confirmed = await showConfirmationSheet(
      context,
      title: decision == 'approved'
          ? context.l10n.kycApproveDocument
          : context.l10n.kycRejectDocument,
      rows: [
        (
          label: context.l10n.idPhotoTitle,
          value: _documentTitle(context, document.type),
        ),
        (
          label: context.l10n.statusLabel,
          value: _documentStatus(context, decision),
        ),
        if (reason != null) (label: context.l10n.reason, value: reason),
      ],
    );
    if (!confirmed || !mounted) return;
    await _perform(
      () => widget.repository.reviewKycDocument(
        documentId: document.id,
        decision: decision,
        reason: reason,
      ),
    );
  }

  Future<List<String>?> _selectPendingDocuments(
    List<KycReviewDocument> documents,
  ) async {
    final pending = documents.where((d) => d.status == 'pending').toList();
    if (pending.isEmpty) return const [];
    final selected = {for (final d in pending) d.id};
    return showDialog<List<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(context.l10n.kycNeedsChanges),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final doc in pending)
                CheckboxListTile(
                  value: selected.contains(doc.id),
                  title: Text(_documentTitle(context, doc.type)),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) => setDialogState(() {
                    if (value == true) {
                      selected.add(doc.id);
                    } else {
                      selected.remove(doc.id);
                    }
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.pop(context, selected.toList()),
              child: Text(context.l10n.confirm),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _decideRegistration(
    String decision, {
    List<KycReviewDocument> documents = const [],
  }) async {
    List<String>? documentIds;
    final needsReason = decision == 'reject' || decision == 'request_changes';
    if (decision == 'request_changes') {
      documentIds = await _selectPendingDocuments(documents);
      if (documentIds == null || !mounted) return;
      if (documentIds.isEmpty) return;
    }
    final reason = needsReason ? await _reason() : null;
    if (needsReason && reason == null || !mounted) return;
    final title = switch (decision) {
      'approve' => context.l10n.kycApproveRegistration,
      'request_changes' => context.l10n.kycNeedsChanges,
      _ => context.l10n.kycRejectRegistration,
    };
    final confirmed = await showConfirmationSheet(
      context,
      title: title,
      rows: [
        (label: context.l10n.requestId, value: widget.submissionId),
        (label: context.l10n.statusLabel, value: title),
        if (reason != null) (label: context.l10n.reason, value: reason),
      ],
    );
    if (!confirmed || !mounted) return;
    final success = await _perform(
      () => widget.repository.decideKycRegistration(
        submissionId: widget.submissionId,
        decision: decision,
        reason: reason,
        documentIds: documentIds,
      ),
    );
    if (success && (decision == 'approve' || decision == 'reject')) {
      if (mounted) Navigator.of(context).pop();
      widget.onChanged();
    }
  }

  Future<bool> _perform(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return false;
      await _reload();
      widget.onChanged();
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failureMessage(context, FailureMapper.from(error))),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: FutureBuilder<KycReviewDetail>(
            future: _detail,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      failureMessage(
                        context,
                        FailureMapper.from(snapshot.error!),
                      ),
                    ),
                    TextButton(
                      onPressed: _reload,
                      child: Text(context.l10n.refreshStatus),
                    ),
                  ],
                );
              }
              final detail = snapshot.data;
              if (detail == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final allDocumentsApproved =
                  detail.documents.length == 3 &&
                  detail.documents.every(
                    (document) => document.status == 'approved',
                  );
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.kycReviewTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: context.l10n.done,
                        onPressed: _busy ? null : () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${detail.memberName} · ${detail.memberNo}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final document in detail.documents)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _documentTitle(
                                            context,
                                            document.type,
                                          ),
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                      ),
                                      Chip(
                                        label: Text(
                                          _documentStatus(
                                            context,
                                            document.status,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (document.signedUrl.isNotEmpty)
                                    SizedBox(
                                      height: 220,
                                      child: GestureDetector(
                                        onTap: () => showDialog<void>(
                                          context: context,
                                          builder: (_) => Dialog(
                                            insetPadding: const EdgeInsets.all(
                                              12,
                                            ),
                                            child: InteractiveViewer(
                                              child: Image.network(
                                                document.signedUrl,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                          ),
                                        ),
                                        child: InteractiveViewer(
                                          child: Image.network(
                                            document.signedUrl,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, __, ___) =>
                                                Center(
                                                  child: Text(
                                                    context
                                                        .l10n
                                                        .photoUnavailable,
                                                  ),
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (document.rejectReason != null)
                                    Text(document.rejectReason!),
                                  if (document.status == 'pending')
                                    Wrap(
                                      alignment: WrapAlignment.end,
                                      spacing: 8,
                                      children: [
                                        OutlinedButton(
                                          onPressed: _busy
                                              ? null
                                              : () => _reviewDocument(
                                                  document,
                                                  'rejected',
                                                ),
                                          child: Text(
                                            context.l10n.kycRejectDocument,
                                          ),
                                        ),
                                        FilledButton(
                                          onPressed: _busy
                                              ? null
                                              : () => _reviewDocument(
                                                  document,
                                                  'approved',
                                                ),
                                          child: Text(
                                            context.l10n.kycApproveDocument,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _decideRegistration('reject'),
                        child: Text(context.l10n.kycRejectRegistration),
                      ),
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _decideRegistration(
                                'request_changes',
                                documents: detail.documents,
                              ),
                        child: Text(context.l10n.kycNeedsChanges),
                      ),
                      FilledButton.icon(
                        onPressed: _busy || !allDocumentsApproved
                            ? null
                            : () => _decideRegistration('approve'),
                        icon: const Icon(Icons.verified_outlined),
                        label: Text(context.l10n.kycApproveRegistration),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _documentTitle(BuildContext context, String type) => switch (type) {
    'id_front' => context.l10n.idFront,
    'id_back' => context.l10n.idBack,
    'liveness_selfie' => context.l10n.livenessSelfie,
    _ => context.l10n.idPhotoTitle,
  };

  String _documentStatus(BuildContext context, String status) =>
      switch (status) {
        'approved' => context.l10n.approvedStatus,
        'rejected' => context.l10n.rejectedStatus,
        _ => context.l10n.pendingStatus,
      };
}
