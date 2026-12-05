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
import 'package:maida_sacco/features/announcements/domain/announcement_models.dart';
import 'package:maida_sacco/features/announcements/presentation/announcement_providers.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';

class AdminAnnouncementsScreen extends ConsumerStatefulWidget {
  const AdminAnnouncementsScreen({super.key});

  @override
  ConsumerState<AdminAnnouncementsScreen> createState() =>
      _AdminAnnouncementsScreenState();
}

class _AdminAnnouncementsScreenState
    extends ConsumerState<AdminAnnouncementsScreen> {
  static const _filters = <String?>[null, 'draft', 'published', 'archived'];
  String? _filter;
  String? _busyId;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null ||
        !(profile.canSecretary ||
            profile.canBoardChair ||
            profile.canControlCommittee)) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.announcementManagement)),
        body: Center(child: Text(context.l10n.accessDenied)),
      );
    }
    final items = ref.watch(adminAnnouncementsProvider(_filter));
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.announcementManagement)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busyId == null ? _edit : null,
        icon: const Icon(Icons.add),
        label: Text(context.l10n.newAnnouncement),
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
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  for (final status in _filters) ...[
                    ChoiceChip(
                      label: Text(
                        status == null
                            ? context.l10n.allStatuses
                            : announcementStatusLabel(context, status),
                      ),
                      selected: _filter == status,
                      onSelected: (_) => setState(() => _filter = status),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Expanded(
              child: items.when(
                data: (list) => RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(adminAnnouncementsProvider(_filter)),
                  child: list.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 60),
                            const Icon(Icons.campaign_outlined, size: 56),
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.noAnnouncements,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                          itemCount: list.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final item = list[index];
                            final busy = _busyId == item.id;
                            return Card(
                              child: ExpansionTile(
                                leading: Icon(
                                  item.pinned
                                      ? Icons.push_pin
                                      : Icons.campaign_outlined,
                                  color: AppColors.navy,
                                ),
                                title: Text(item.title),
                                subtitle: Text(
                                  '${announcementStatusLabel(context, item.status)} · ${item.audience}',
                                ),
                                childrenPadding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  16,
                                ),
                                expandedCrossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  Text(item.body),
                                  if (item.publishedAt != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      AddisTime.format(item.publishedAt!),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: busy
                                            ? null
                                            : () => _edit(item),
                                        icon: const Icon(Icons.edit_outlined),
                                        label: Text(context.l10n.edit),
                                      ),
                                      if (item.status == 'draft')
                                        FilledButton.icon(
                                          onPressed: busy
                                              ? null
                                              : () => _publish(item),
                                          icon: const Icon(
                                            Icons.publish_outlined,
                                          ),
                                          label: Text(
                                            context.l10n.publishAnnouncement,
                                          ),
                                        ),
                                      if (item.status != 'archived')
                                        TextButton.icon(
                                          onPressed: busy
                                              ? null
                                              : () => _archive(item),
                                          icon: const Icon(
                                            Icons.archive_outlined,
                                          ),
                                          label: Text(
                                            context.l10n.archiveAnnouncement,
                                          ),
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
                  onRetry: () =>
                      ref.invalidate(adminAnnouncementsProvider(_filter)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit([Announcement? existing]) async {
    final result = await showDialog<_AnnouncementFormResult>(
      context: context,
      builder: (context) => _AnnouncementFormDialog(existing: existing),
    );
    if (result == null) return;
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() => _busyId = existing?.id ?? 'new');
    try {
      await ref
          .read(announcementRepositoryProvider)
          .save(
            id: existing?.id,
            title: result.title,
            body: result.body,
            audience: result.audience,
            pinned: result.pinned,
          );
      ref.invalidate(adminAnnouncementsProvider(null));
      for (final status in _filters) {
        ref.invalidate(adminAnnouncementsProvider(status));
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.announcementSaved)));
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

  Future<void> _publish(Announcement item) async {
    setState(() => _busyId = item.id);
    try {
      await ref.read(announcementRepositoryProvider).publish(item.id);
      for (final status in _filters) {
        ref.invalidate(adminAnnouncementsProvider(status));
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

  Future<void> _archive(Announcement item) async {
    setState(() => _busyId = item.id);
    try {
      await ref.read(announcementRepositoryProvider).archive(item.id);
      for (final status in _filters) {
        ref.invalidate(adminAnnouncementsProvider(status));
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

String announcementStatusLabel(BuildContext context, String status) {
  return switch (status) {
    'draft' => context.l10n.statusDraft,
    'published' => context.l10n.statusPublished,
    'archived' => context.l10n.statusArchived,
    _ => status,
  };
}

class _AnnouncementFormResult {
  const _AnnouncementFormResult({
    required this.title,
    required this.body,
    required this.audience,
    required this.pinned,
  });

  final String title;
  final String body;
  final String audience;
  final bool pinned;
}

class _AnnouncementFormDialog extends StatefulWidget {
  const _AnnouncementFormDialog({this.existing});

  final Announcement? existing;

  @override
  State<_AnnouncementFormDialog> createState() =>
      _AnnouncementFormDialogState();
}

class _AnnouncementFormDialogState extends State<_AnnouncementFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _body = TextEditingController(text: widget.existing?.body);
  late String _audience = widget.existing?.audience ?? 'members';
  late bool _pinned = widget.existing?.pinned ?? false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? context.l10n.newAnnouncement
            : context.l10n.edit,
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _title,
                  decoration: InputDecoration(
                    labelText: context.l10n.titleLabel,
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? context.l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _body,
                  minLines: 4,
                  maxLines: 8,
                  decoration: InputDecoration(
                    labelText: context.l10n.bodyLabel,
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? context.l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _audience,
                  decoration: InputDecoration(labelText: context.l10n.audience),
                  items: [
                    DropdownMenuItem(
                      value: 'members',
                      child: Text(context.l10n.audienceMembers),
                    ),
                    DropdownMenuItem(
                      value: 'staff',
                      child: Text(context.l10n.audienceStaff),
                    ),
                    DropdownMenuItem(
                      value: 'all',
                      child: Text(context.l10n.audienceAll),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _audience = value ?? 'members'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _pinned,
                  onChanged: (value) => setState(() => _pinned = value),
                  title: Text(context.l10n.pinned),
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
            Navigator.of(context).pop(
              _AnnouncementFormResult(
                title: _title.text.trim(),
                body: _body.text.trim(),
                audience: _audience,
                pinned: _pinned,
              ),
            );
          },
          child: Text(context.l10n.save),
        ),
      ],
    );
  }
}
