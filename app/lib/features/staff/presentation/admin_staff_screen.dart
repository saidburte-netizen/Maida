import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

class AdminStaffScreen extends ConsumerStatefulWidget {
  const AdminStaffScreen({super.key});

  @override
  ConsumerState<AdminStaffScreen> createState() => _AdminStaffScreenState();
}

class _AdminStaffScreenState extends ConsumerState<AdminStaffScreen> {
  String? _busyId;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final canManage = profile?.hasRole(StaffRole.admin) ?? false;
    final canView =
        canManage ||
        (profile?.canBoardChair ?? false) ||
        (profile?.canControlCommittee ?? false);
    if (!canView) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.staffManagement)),
        body: Center(child: Text(context.l10n.accessDenied)),
      );
    }
    final staff = ref.watch(staffListProvider);
    final duties = ref.watch(dutiesProvider);
    final offline = ref.watch(isOfflineProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.staffManagement)),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: _busyId == null ? () => _createStaff(duties) : null,
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(context.l10n.addStaff),
            )
          : null,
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
              child: staff.when(
                data: (items) => RefreshIndicator(
                  onRefresh: () async {
                    ref
                      ..invalidate(staffListProvider)
                      ..invalidate(dutiesProvider);
                  },
                  child: items.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 60),
                            const Icon(Icons.groups_outlined, size: 56),
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.noStaff,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) => _StaffCard(
                            member: items[index],
                            canManage: canManage,
                            busy: _busyId == items[index].userId,
                            offline: offline,
                            onEdit: () => _editProfile(items[index]),
                            onAssign: () => _assignDuty(items[index], duties),
                            onDeactivate: () => _deactivate(items[index]),
                          ),
                        ),
                ),
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(staffListProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createStaff(AsyncValue<List<StaffDuty>> duties) async {
    final result = await showDialog<_StaffFormResult>(
      context: context,
      builder: (context) => const _StaffFormDialog(),
    );
    if (result == null) return;
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() => _busyId = 'new');
    try {
      await ref
          .read(staffRepositoryProvider)
          .createStaff(
            phone: result.phone,
            password: result.password,
            displayName: result.displayName,
            title: result.title,
            role: result.role,
          );
      ref
        ..invalidate(staffListProvider)
        ..invalidate(dutiesProvider);
      if (mounted) _snack(context.l10n.staffCreated);
    } catch (error) {
      if (mounted) {
        setState(() => _error = failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _editProfile(StaffMember member) async {
    final result = await showDialog<_ProfileFormResult>(
      context: context,
      builder: (context) => _ProfileFormDialog(member: member),
    );
    if (result == null) return;
    setState(() => _busyId = member.userId);
    try {
      await ref
          .read(staffRepositoryProvider)
          .upsertStaffProfile(
            userId: member.userId,
            displayName: result.displayName,
            title: result.title,
            phone: result.phone,
            active: member.active,
          );
      ref.invalidate(staffListProvider);
    } catch (error) {
      if (mounted) {
        setState(() => _error = failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _assignDuty(
    StaffMember member,
    AsyncValue<List<StaffDuty>> duties,
  ) async {
    final available = duties.valueOrNull ?? const <StaffDuty>[];
    if (available.isEmpty) {
      setState(() => _error = context.l10n.noDuties);
      return;
    }
    final duty = await showDialog<StaffDuty>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.assignDuty),
        children: [
          for (final item in available)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(item),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title),
                  if (item.description != null)
                    Text(
                      item.description!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    if (duty == null) return;
    setState(() => _busyId = member.userId);
    try {
      await ref
          .read(staffRepositoryProvider)
          .assignDuty(userId: member.userId, dutyCode: duty.code);
      ref.invalidate(staffListProvider);
    } catch (error) {
      if (mounted) {
        setState(() => _error = failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _deactivate(StaffMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.deactivateStaff),
        content: Text(context.l10n.deactivateStaffBody),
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
    if (confirmed != true) return;
    setState(() => _busyId = member.userId);
    try {
      await ref
          .read(staffRepositoryProvider)
          .deactivateStaff(member.userId);
      ref.invalidate(staffListProvider);
      if (mounted) _snack(context.l10n.staffDeactivated);
    } catch (error) {
      if (mounted) {
        setState(() => _error = failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.member,
    required this.canManage,
    required this.busy,
    required this.offline,
    required this.onEdit,
    required this.onAssign,
    required this.onDeactivate,
  });

  final StaffMember member;
  final bool canManage;
  final bool busy;
  final bool offline;
  final VoidCallback onEdit;
  final VoidCallback onAssign;
  final VoidCallback onDeactivate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: member.active
              ? AppColors.navy.withValues(alpha: 0.1)
              : AppColors.alert.withValues(alpha: 0.1),
          foregroundColor: member.active ? AppColors.navy : AppColors.alert,
          child: const Icon(Icons.person_outline),
        ),
        title: Text(member.displayName),
        subtitle: Text(
          [
            if (member.title != null) member.title!,
            member.roles.join(', '),
          ].join(' · '),
        ),
        trailing: Icon(
          member.active ? Icons.check_circle_outline : Icons.block,
          color: member.active ? AppColors.navy : AppColors.alert,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (member.phone != null) Text(member.phone!),
          const SizedBox(height: 8),
          Text(
            context.l10n.currentDuties,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          if (member.duties.isEmpty)
            Text(
              context.l10n.noDuties,
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final duty in member.duties)
                  Chip(label: Text(duty.title)),
              ],
            ),
          if (canManage) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy || offline ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(context.l10n.editProfile),
                ),
                FilledButton.tonalIcon(
                  onPressed: busy || offline ? null : onAssign,
                  icon: const Icon(Icons.assignment_outlined),
                  label: Text(context.l10n.assignDuty),
                ),
                if (member.active)
                  TextButton.icon(
                    onPressed: busy || offline ? null : onDeactivate,
                    icon: const Icon(Icons.block),
                    label: Text(context.l10n.deactivate),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StaffFormResult {
  const _StaffFormResult({
    required this.phone,
    required this.password,
    required this.displayName,
    required this.title,
    required this.role,
  });

  final String phone;
  final String password;
  final String displayName;
  final String title;
  final String role;
}

class _StaffFormDialog extends StatefulWidget {
  const _StaffFormDialog();

  @override
  State<_StaffFormDialog> createState() => _StaffFormDialogState();
}

class _StaffFormDialogState extends State<_StaffFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _displayName = TextEditingController();
  final _title = TextEditingController();
  String _role = 'secretary';

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    _displayName.dispose();
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.addStaff),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _displayName,
                  decoration: InputDecoration(
                    labelText: context.l10n.fullName,
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? context.l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _title,
                  decoration: InputDecoration(
                    labelText: context.l10n.titleLabel,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: context.l10n.phoneNumber,
                    hintText: context.l10n.phoneExample,
                  ),
                  validator: (value) =>
                      (value?.trim().startsWith('+251') ?? false)
                      ? null
                      : context.l10n.invalidPhone,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: context.l10n.password,
                    helperText: context.l10n.passwordMinHint,
                  ),
                  validator: (value) => (value?.length ?? 0) >= 8
                      ? null
                      : context.l10n.passwordMinHint,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _role,
                  decoration: InputDecoration(
                    labelText: context.l10n.role,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'secretary',
                      child: Text('Secretary'),
                    ),
                    DropdownMenuItem(
                      value: 'treasurer',
                      child: Text('Treasurer'),
                    ),
                    DropdownMenuItem(
                      value: 'board_chair',
                      child: Text('Board chair'),
                    ),
                    DropdownMenuItem(
                      value: 'control_committee',
                      child: Text('Control committee'),
                    ),
                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  ],
                  onChanged: (value) =>
                      setState(() => _role = value ?? 'secretary'),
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
              _StaffFormResult(
                phone: _phone.text.trim(),
                password: _password.text,
                displayName: _displayName.text.trim(),
                title: _title.text.trim(),
                role: _role,
              ),
            );
          },
          child: Text(context.l10n.create),
        ),
      ],
    );
  }
}

class _ProfileFormResult {
  const _ProfileFormResult({
    required this.displayName,
    this.title,
    this.phone,
  });

  final String displayName;
  final String? title;
  final String? phone;
}

class _ProfileFormDialog extends StatefulWidget {
  const _ProfileFormDialog({required this.member});

  final StaffMember member;

  @override
  State<_ProfileFormDialog> createState() => _ProfileFormDialogState();
}

class _ProfileFormDialogState extends State<_ProfileFormDialog> {
  late final _displayName = TextEditingController(
    text: widget.member.displayName,
  );
  late final _title = TextEditingController(text: widget.member.title);
  late final _phone = TextEditingController(text: widget.member.phone);

  @override
  void dispose() {
    _displayName.dispose();
    _title.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.editProfile),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _displayName,
              decoration: InputDecoration(labelText: context.l10n.fullName),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _title,
              decoration: InputDecoration(labelText: context.l10n.titleLabel),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: context.l10n.phoneNumber),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            _ProfileFormResult(
              displayName: _displayName.text.trim(),
              title: _title.text.trim().isEmpty ? null : _title.text.trim(),
              phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
            ),
          ),
          child: Text(context.l10n.save),
        ),
      ],
    );
  }
}
