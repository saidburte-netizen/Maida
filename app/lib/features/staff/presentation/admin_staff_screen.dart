import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/l10n/validation_l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/core/utils/validators.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

const _staffRoles = <String>[
  'secretary',
  'treasurer',
  'board_chair',
  'control_committee',
  'admin',
  'registration_reviewer',
  'support',
  'cashier',
  'loan_officer',
  'accountant',
  'finance_manager',
];

String staffRoleLabel(BuildContext context, String role) {
  return switch (role) {
    'secretary' => context.l10n.roleSecretary,
    'treasurer' => context.l10n.roleTreasurer,
    'board_chair' => context.l10n.roleBoardChair,
    'control_committee' => context.l10n.roleControlCommittee,
    'admin' => context.l10n.roleAdmin,
    'registration_reviewer' => context.l10n.roleRegistrationReviewer,
    'support' => context.l10n.roleSupport,
    'cashier' => context.l10n.roleCashier,
    'loan_officer' => context.l10n.roleLoanOfficer,
    'accountant' => context.l10n.roleAccountant,
    'finance_manager' => context.l10n.roleFinanceManager,
    _ => role,
  };
}

String generateStrongPassword() {
  const alphabet =
      'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#%*';
  const required = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';
  final random = Random.secure();
  final chars = <String>[
    for (var i = 0; i < 16; i++) alphabet[random.nextInt(alphabet.length)],
  ];
  // Guarantee at least one required alphanumeric character.
  chars[0] = required[random.nextInt(required.length)];
  return chars.join();
}

class AdminStaffScreen extends ConsumerStatefulWidget {
  const AdminStaffScreen({super.key});

  @override
  ConsumerState<AdminStaffScreen> createState() => _AdminStaffScreenState();
}

class _AdminStaffScreenState extends ConsumerState<AdminStaffScreen> {
  Future<void> _createStaff() async {
    final input = await showDialog<_StaffCreateInput>(
      context: context,
      builder: (_) => const _StaffCreateDialog(),
    );
    if (input == null || !mounted) return;
    if (ref.read(isOfflineProvider)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.cannotWriteOffline)));
      return;
    }
    try {
      await ref
          .read(staffRepositoryProvider)
          .createStaff(
            email: input.email,
            phone: input.phone,
            password: input.password,
            displayName: input.displayName,
            title: input.title,
            role: input.role,
          );
      ref
        ..invalidate(staffListProvider)
        ..invalidate(adminTasksProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.staffCreated)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failureMessage(context, FailureMapper.from(error))),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final canManage = profile?.canManageStaff ?? false;
    final canView = canManage || (profile?.canViewStaff ?? false);
    if (!canView) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.staffManagement)),
        body: Center(child: Text(context.l10n.accessDenied)),
      );
    }
    if (canManage) {
      return DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: Text(context.l10n.staffManagement),
            bottom: TabBar(
              tabs: [
                Tab(text: context.l10n.staffOnly),
                Tab(text: context.l10n.members),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _createStaff,
            icon: const Icon(Icons.person_add_alt_1),
            label: Text(context.l10n.addStaff),
          ),
          body: const TabBarView(children: [_StaffTab(), _MembersTab()]),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.staffManagement)),
      body: const _StaffTab(),
    );
  }
}

class _StaffTab extends ConsumerStatefulWidget {
  const _StaffTab();

  @override
  ConsumerState<_StaffTab> createState() => _StaffTabState();
}

class _StaffTabState extends ConsumerState<_StaffTab> {
  final _search = TextEditingController();
  String _role = '';
  String _active = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final staff = ref.watch(staffListProvider);
    // Non-admin viewing roles do not get mutation controls.
    final mayMutate = profile?.canManageStaff ?? false;

    return SafeArea(
      child: Column(
        children: [
          const OfflineBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: context.l10n.search,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => setState(_search.clear),
                        icon: const Icon(Icons.clear),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _role.isEmpty ? null : _role,
                    decoration: InputDecoration(
                      labelText: context.l10n.role,
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(context.l10n.allRoles),
                      ),
                      for (final role in _staffRoles)
                        DropdownMenuItem(
                          value: role,
                          child: Text(staffRoleLabel(context, role)),
                        ),
                    ],
                    onChanged: (value) => setState(() => _role = value ?? ''),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _active.isEmpty ? null : _active,
                    decoration: InputDecoration(
                      labelText: context.l10n.statusLabel,
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(context.l10n.allStatuses),
                      ),
                      DropdownMenuItem(
                        value: 'active',
                        child: Text(context.l10n.active),
                      ),
                      DropdownMenuItem(
                        value: 'inactive',
                        child: Text(context.l10n.inactive),
                      ),
                    ],
                    onChanged: (value) => setState(() => _active = value ?? ''),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: staff.when(
              data: (items) {
                final query = _search.text.trim().toLowerCase();
                final filtered = items.where((member) {
                  if (!member.matches(query)) return false;
                  if (_role.isNotEmpty && !member.roles.contains(_role)) {
                    return false;
                  }
                  if (_active == 'active' && !member.active) return false;
                  if (_active == 'inactive' && member.active) return false;
                  return true;
                }).toList();
                if (items.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 60),
                      const Icon(Icons.groups_outlined, size: 56),
                      const SizedBox(height: 12),
                      Text(context.l10n.noStaff, textAlign: TextAlign.center),
                    ],
                  );
                }
                if (filtered.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 60),
                      Text(
                        context.l10n.noMatchingStaff,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(staffListProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final member = filtered[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: member.active
                                        ? AppColors.navy.withValues(alpha: 0.1)
                                        : AppColors.alert.withValues(
                                            alpha: 0.1,
                                          ),
                                    foregroundColor: member.active
                                        ? AppColors.navy
                                        : AppColors.alert,
                                    child: const Icon(Icons.person_outline),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          member.displayName,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                        if (member.email != null &&
                                            member.email!.isNotEmpty)
                                          Text(member.email!),
                                        if (member.phone != null &&
                                            member.phone!.isNotEmpty)
                                          Text(member.phone!),
                                      ],
                                    ),
                                  ),
                                  Chip(
                                    label: Text(
                                      member.active
                                          ? context.l10n.active
                                          : context.l10n.inactive,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final role in member.roles)
                                    Chip(
                                      label: Text(
                                        staffRoleLabel(context, role),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${context.l10n.lastSignIn}: '
                                '${member.lastSignInAt == null ? context.l10n.never : AddisTime.format(member.lastSignInAt!)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              if (mayMutate) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () => _edit(context, member),
                                      icon: const Icon(Icons.edit_outlined),
                                      label: Text(context.l10n.editStaff),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => _toggle(context, member),
                                      icon: Icon(
                                        member.active
                                            ? Icons.block
                                            : Icons.check_circle_outline,
                                      ),
                                      label: Text(
                                        member.active
                                            ? context.l10n.disable
                                            : context.l10n.enable,
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => _reset(context, member),
                                      icon: const Icon(Icons.key_outlined),
                                      label: Text(
                                        context.l10n.resetStaffPassword,
                                      ),
                                    ),
                                    if (member.roles.any(
                                      (role) =>
                                          role == 'support' ||
                                          role == 'loan_officer' ||
                                          role == 'admin',
                                    ))
                                      FilledButton.tonalIcon(
                                        onPressed: () => _task(context, member),
                                        icon: const Icon(Icons.assignment_add),
                                        label: Text(context.l10n.assignTask),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AppErrorView(
                error: error,
                onRetry: () => ref.invalidate(staffListProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, StaffMember member) async {
    final input = await showDialog<_StaffEditInput>(
      context: context,
      builder: (_) => _StaffEditDialog(member: member),
    );
    if (input == null || !context.mounted) return;
    await _run(
      context,
      () => ref
          .read(staffRepositoryProvider)
          .updateStaff(
            userId: member.userId,
            displayName: input.displayName,
            title: input.title,
            phone: input.phone,
            role: input.role,
            active: member.active,
          ),
      context.l10n.staffUpdated,
    );
  }

  Future<void> _toggle(BuildContext context, StaffMember member) async {
    final next = !member.active;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          next
              ? dialogContext.l10n.enableStaff
              : dialogContext.l10n.disableStaff,
        ),
        content: Text(
          next
              ? dialogContext.l10n.enableStaffBody
              : dialogContext.l10n.disableStaffBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(dialogContext.l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _run(
      context,
      () => ref
          .read(staffRepositoryProvider)
          .updateStaff(
            userId: member.userId,
            displayName: member.displayName,
            title: member.title,
            phone: member.phone,
            active: next,
          ),
      next ? context.l10n.staffEnabled : context.l10n.staffDisabled,
    );
  }

  Future<void> _reset(BuildContext context, StaffMember member) async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => _ResetPasswordDialog(title: member.displayName),
    );
    if (password == null || !context.mounted) return;
    await _run(
      context,
      () => ref
          .read(staffRepositoryProvider)
          .resetPassword(userId: member.userId, password: password),
      context.l10n.staffPasswordReset,
    );
  }

  Future<void> _task(BuildContext context, StaffMember member) async {
    final input = await showDialog<_TaskInput>(
      context: context,
      builder: (_) => _AssignTaskDialog(member: member),
    );
    if (input == null || !context.mounted) return;
    await _run(
      context,
      () => ref
          .read(staffRepositoryProvider)
          .adminAssignTask(
            assigneeId: member.userId,
            queue: input.queue,
            title: input.title,
            description: input.description,
            priority: input.priority,
            idempotencyKey: Idempotency.next(),
          ),
      context.l10n.taskAssigned,
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
    String success,
  ) async {
    if (ref.read(isOfflineProvider)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.cannotWriteOffline)));
      return;
    }
    try {
      await action();
      ref
        ..invalidate(staffListProvider)
        ..invalidate(adminTasksProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(success)));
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
}

class _MembersTab extends ConsumerStatefulWidget {
  const _MembersTab();

  @override
  ConsumerState<_MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends ConsumerState<_MembersTab> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(memberSearchProvider(_query));
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value.trim()),
              decoration: InputDecoration(
                labelText: context.l10n.searchMembers,
                prefixIcon: const Icon(Icons.search),
                helperText: context.l10n.memberPasswordResetHint,
              ),
            ),
          ),
          if (_query.isEmpty)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    context.l10n.memberPasswordResetHint,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: results.when(
                data: (items) => items.isEmpty
                    ? Center(child: Text(context.l10n.noMembersFound))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final member = items[index];
                          return Card(
                            child: ListTile(
                              title: Text(member.fullName),
                              subtitle: Text(
                                [
                                  member.memberNo,
                                  if (member.email != null) member.email!,
                                  if (member.phone != null) member.phone!,
                                  if (member.status != null) member.status!,
                                ].join(' · '),
                              ),
                              trailing: FilledButton.tonalIcon(
                                onPressed: () => _reset(context, member),
                                icon: const Icon(Icons.key_outlined),
                                label: Text(context.l10n.resetPassword),
                              ),
                            ),
                          );
                        },
                      ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(memberSearchProvider(_query)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _reset(BuildContext context, StaffSearchMember member) async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => _ResetPasswordDialog(title: member.fullName),
    );
    if (password == null || !context.mounted) return;
    try {
      await ref
          .read(staffRepositoryProvider)
          .resetPassword(userId: member.id, password: password);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.staffPasswordReset)),
        );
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
}

class _StaffCreateInput {
  const _StaffCreateInput({
    required this.email,
    required this.phone,
    required this.password,
    required this.displayName,
    required this.title,
    required this.role,
  });

  final String email;
  final String? phone;
  final String password;
  final String displayName;
  final String? title;
  final String role;
}

class _StaffEditInput {
  const _StaffEditInput({
    required this.displayName,
    required this.title,
    required this.phone,
    required this.role,
  });

  final String displayName;
  final String? title;
  final String? phone;
  final String role;
}

class _StaffCreateDialog extends StatefulWidget {
  const _StaffCreateDialog();

  @override
  State<_StaffCreateDialog> createState() => _StaffCreateDialogState();
}

class _StaffCreateDialogState extends State<_StaffCreateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _displayName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _title = TextEditingController();
  final _password = TextEditingController();
  String _role = 'secretary';
  bool _showPassword = true;

  @override
  void initState() {
    super.initState();
    _password.text = generateStrongPassword();
  }

  @override
  void dispose() {
    _displayName.dispose();
    _email.dispose();
    _phone.dispose();
    _title.dispose();
    _password.dispose();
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _displayName,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: context.l10n.fullName),
                  validator: (value) => validationMessage(
                    context,
                    Validators.requiredName(value),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: context.l10n.emailLabel,
                  ),
                  validator: (value) {
                    final result =
                        Validators.required(value) ?? Validators.email(value);
                    return validationMessage(context, result);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: context.l10n.phoneNumber,
                    hintText: context.l10n.phoneExample,
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return null;
                    return validationMessage(context, Validators.phone(text));
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _title,
                  decoration: InputDecoration(
                    labelText: context.l10n.titleLabel,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _role,
                  decoration: InputDecoration(labelText: context.l10n.role),
                  items: [
                    for (final role in _staffRoles)
                      DropdownMenuItem(
                        value: role,
                        child: Text(staffRoleLabel(context, role)),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _role = value ?? 'secretary'),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _password,
                        obscureText: !_showPassword,
                        decoration: InputDecoration(
                          labelText: context.l10n.password,
                          helperText: context.l10n.passwordMinHint,
                        ),
                        validator: (value) => (value?.length ?? 0) >= 8
                            ? null
                            : context.l10n.passwordTooShort,
                      ),
                    ),
                    IconButton(
                      tooltip: _showPassword
                          ? context.l10n.hidePassword
                          : context.l10n.showPassword,
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(
                      () => _password.text = generateStrongPassword(),
                    ),
                    icon: const Icon(Icons.casino_outlined),
                    label: Text(context.l10n.generatePassword),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(
              context,
              _StaffCreateInput(
                email: _email.text.trim().toLowerCase(),
                phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
                password: _password.text,
                displayName: _displayName.text.trim(),
                title: _title.text.trim().isEmpty ? null : _title.text.trim(),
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

class _StaffEditDialog extends StatefulWidget {
  const _StaffEditDialog({required this.member});

  final StaffMember member;

  @override
  State<_StaffEditDialog> createState() => _StaffEditDialogState();
}

class _StaffEditDialogState extends State<_StaffEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _displayName = TextEditingController(
    text: widget.member.displayName,
  );
  late final _title = TextEditingController(text: widget.member.title ?? '');
  late final _phone = TextEditingController(text: widget.member.phone ?? '');
  late String _role = widget.member.roles.contains('admin')
      ? 'admin'
      : widget.member.roles.isNotEmpty
      ? widget.member.roles.first
      : 'support';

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
      title: Text(context.l10n.editStaff),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _displayName,
                decoration: InputDecoration(labelText: context.l10n.fullName),
                validator: (value) =>
                    validationMessage(context, Validators.requiredName(value)),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: context.l10n.phoneNumber,
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return null;
                  return validationMessage(context, Validators.phone(text));
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _title,
                decoration: InputDecoration(labelText: context.l10n.titleLabel),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _role,
                decoration: InputDecoration(labelText: context.l10n.role),
                items: [
                  for (final role in _staffRoles)
                    DropdownMenuItem(
                      value: role,
                      child: Text(staffRoleLabel(context, role)),
                    ),
                ],
                onChanged: (value) => setState(() => _role = value ?? _role),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(
              context,
              _StaffEditInput(
                displayName: _displayName.text.trim(),
                title: _title.text.trim().isEmpty ? null : _title.text.trim(),
                phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
                role: _role,
              ),
            );
          },
          child: Text(context.l10n.save),
        ),
      ],
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.title});

  final String title;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _show = true;

  @override
  void initState() {
    super.initState();
    _password.text = generateStrongPassword();
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.resetStaffPassword),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title),
            const SizedBox(height: 8),
            Text(
              context.l10n.resetStaffPasswordBody,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _password,
                    obscureText: !_show,
                    decoration: InputDecoration(
                      labelText: context.l10n.newPassword,
                      helperText: context.l10n.passwordMinHint,
                    ),
                    validator: (value) => (value?.length ?? 0) >= 8
                        ? null
                        : context.l10n.passwordTooShort,
                  ),
                ),
                IconButton(
                  tooltip: _show
                      ? context.l10n.hidePassword
                      : context.l10n.showPassword,
                  onPressed: () => setState(() => _show = !_show),
                  icon: Icon(
                    _show
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    setState(() => _password.text = generateStrongPassword()),
                icon: const Icon(Icons.casino_outlined),
                label: Text(context.l10n.generatePassword),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(context, _password.text);
          },
          child: Text(context.l10n.confirm),
        ),
      ],
    );
  }
}

class _TaskInput {
  const _TaskInput({
    required this.queue,
    required this.title,
    required this.description,
    required this.priority,
  });

  final String queue;
  final String title;
  final String? description;
  final String priority;
}

class _AssignTaskDialog extends StatefulWidget {
  const _AssignTaskDialog({required this.member});

  final StaffMember member;

  @override
  State<_AssignTaskDialog> createState() => _AssignTaskDialogState();
}

class _AssignTaskDialogState extends State<_AssignTaskDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  String _queue = 'general';
  String _priority = 'normal';

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.assignTask),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.member.displayName),
              const SizedBox(height: 10),
              TextFormField(
                controller: _title,
                decoration: InputDecoration(labelText: context.l10n.taskTitle),
                validator: (value) => (value?.trim().length ?? 0) >= 2
                    ? null
                    : context.l10n.requiredField,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _description,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: context.l10n.taskDescription,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _queue,
                decoration: InputDecoration(
                  labelText: context.l10n.taskQueueLabel,
                ),
                items: [
                  DropdownMenuItem(
                    value: 'general',
                    child: Text(context.l10n.queueGeneral),
                  ),
                  DropdownMenuItem(
                    value: 'account',
                    child: Text(context.l10n.queueAccount),
                  ),
                  DropdownMenuItem(
                    value: 'payments',
                    child: Text(context.l10n.queuePayments),
                  ),
                  DropdownMenuItem(
                    value: 'kyc_follow_up',
                    child: Text(context.l10n.queueKycFollowUp),
                  ),
                  DropdownMenuItem(
                    value: 'loans',
                    child: Text(context.l10n.queueLoans),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _queue = value ?? 'general'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _priority,
                decoration: InputDecoration(
                  labelText: context.l10n.taskPriority,
                ),
                items: [
                  DropdownMenuItem(
                    value: 'low',
                    child: Text(context.l10n.priorityLow),
                  ),
                  DropdownMenuItem(
                    value: 'normal',
                    child: Text(context.l10n.priorityNormal),
                  ),
                  DropdownMenuItem(
                    value: 'high',
                    child: Text(context.l10n.priorityHigh),
                  ),
                  DropdownMenuItem(
                    value: 'urgent',
                    child: Text(context.l10n.priorityUrgent),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _priority = value ?? 'normal'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(
              context,
              _TaskInput(
                queue: _queue,
                title: _title.text.trim(),
                description: _description.text.trim().isEmpty
                    ? null
                    : _description.text.trim(),
                priority: _priority,
              ),
            );
          },
          child: Text(context.l10n.create),
        ),
      ],
    );
  }
}
