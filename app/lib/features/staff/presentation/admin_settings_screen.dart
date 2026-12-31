import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() =>
      _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  String? _busyKey;

  Future<void> _edit(AdminSetting setting) async {
    final value = await showDialog<Object>(
      context: context,
      builder: (context) => _SettingDialog(setting: setting),
    );
    if (value == null || !mounted) return;

    setState(() => _busyKey = setting.key);
    try {
      await ref
          .read(staffRepositoryProvider)
          .updateSetting(key: setting.key, value: value);
      ref.invalidate(adminSettingsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.adminSettingSaved)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureMessage(context, FailureMapper.from(error))),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyKey = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null || !profile.hasRole(StaffRole.admin)) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.adminSettings)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(context.l10n.accessDenied, textAlign: TextAlign.center),
          ),
        ),
      );
    }

    final offline = ref.watch(isOfflineProvider);
    final settings = ref.watch(adminSettingsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.adminSettings),
        actions: [
          IconButton(
            tooltip: context.l10n.refresh,
            onPressed: () => ref.invalidate(adminSettingsProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: settings.when(
                data: (items) => RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(adminSettingsProvider);
                    await ref.read(adminSettingsProvider.future);
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _introCard(context),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        _emptyCard(context)
                      else
                        for (final item in items) ...[
                          _SettingCard(
                            setting: item,
                            busy: _busyKey == item.key,
                            enabled: !offline && _busyKey == null,
                            onTap: () => _edit(item),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(adminSettingsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _introCard(BuildContext context) {
    return Card(
      color: AppColors.navy,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.tune, color: AppColors.gold, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.adminSettings,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.adminSettingsSubtitle,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.tune, size: 42, color: AppColors.slate),
            const SizedBox(height: 10),
            Text(
              context.l10n.noData,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  const _SettingCard({
    required this.setting,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  final AdminSetting setting;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        enabled: enabled,
        leading: Icon(
          _icon(setting.key),
          color: enabled ? AppColors.navy : AppColors.slate,
        ),
        title: Text(_title(context, setting.key)),
        subtitle: Text(_value(context, setting)),
        trailing: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.chevron_right),
        onTap: enabled ? onTap : null,
      ),
    );
  }

  static IconData _icon(String key) {
    return switch (key) {
      'approval_threshold_etb' => Icons.approval_outlined,
      'id_rejection_retention_days' => Icons.hourglass_bottom,
      'kyc_required_types' => Icons.badge_outlined,
      'share_market_open' => Icons.lock_open_outlined,
      'share_approval_limit_etb' => Icons.verified_outlined,
      'share_message_rate_limit' => Icons.speed_outlined,
      'share_public_name' => Icons.label_outline,
      'price_update_hours' => Icons.schedule_outlined,
      _ => Icons.settings_outlined,
    };
  }

  static bool _isBool(String key) => key == 'share_market_open';

  static bool _isDecimal(String key) =>
      key == 'approval_threshold_etb' || key == 'share_approval_limit_etb';

  static bool _isText(String key) => key == 'share_public_name';

  static bool _boolOf(AdminSetting setting) =>
      setting.value == true || setting.textValue == 'true';

  static String _title(BuildContext context, String key) {
    return switch (key) {
      'approval_threshold_etb' => context.l10n.adminSettingApprovalThreshold,
      'id_rejection_retention_days' => context.l10n.adminSettingIdRetention,
      'kyc_required_types' => context.l10n.adminSettingKycTypes,
      'share_market_open' => context.l10n.adminSettingShareMarketOpen,
      'share_approval_limit_etb' => context.l10n.adminSettingShareApprovalLimit,
      'share_message_rate_limit' =>
        context.l10n.adminSettingShareMessageRateLimit,
      'share_public_name' => context.l10n.adminSettingSharePublicName,
      'price_update_hours' => context.l10n.adminSettingPriceUpdateHours,
      _ => key,
    };
  }

  static String _value(BuildContext context, AdminSetting setting) {
    return switch (setting.key) {
      'approval_threshold_etb' => Money.formatEtb(setting.textValue),
      'id_rejection_retention_days' => setting.textValue,
      'kyc_required_types' =>
        setting.stringList.map((type) => _kycLabel(context, type)).join(', '),
      'share_market_open' =>
        _boolOf(setting)
            ? context.l10n.marketOpen
            : context.l10n.marketClosedTitle,
      'share_approval_limit_etb' =>
        (double.tryParse(setting.textValue) ?? 0) <= 0
            ? context.l10n.adminSettingUnlimited
            : Money.formatEtb(setting.textValue),
      'share_message_rate_limit' => context.l10n.adminSettingMessagesPer10Min(
        int.tryParse(setting.textValue) ?? 0,
      ),
      'share_public_name' => setting.textValue,
      'price_update_hours' => setting.textValue,
      _ => setting.textValue,
    };
  }

  static String _kycLabel(BuildContext context, String type) {
    return switch (type) {
      'national_id' => context.l10n.kycNationalId,
      'kebele_id' => context.l10n.kycKebeleId,
      'passport' => context.l10n.kycPassport,
      _ => type,
    };
  }
}

class _SettingDialog extends StatefulWidget {
  const _SettingDialog({required this.setting});

  final AdminSetting setting;

  @override
  State<_SettingDialog> createState() => _SettingDialogState();
}

class _SettingDialogState extends State<_SettingDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  late final Set<String> _types;
  late bool _enabled;

  String get _key => widget.setting.key;

  bool get _isKycTypes => _key == 'kyc_required_types';

  bool get _isBool => _SettingCard._isBool(_key);

  bool get _isText => _SettingCard._isText(_key);

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.setting.textValue);
    _types = widget.setting.stringList.toSet();
    _enabled = _SettingCard._boolOf(widget.setting);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _amount(String? value) {
    final text = (value ?? '').trim();
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) {
      return context.l10n.adminSettingInvalid;
    }
    return null;
  }

  String? _days(String? value) {
    final days = int.tryParse((value ?? '').trim());
    if (days == null || days < 1 || days > 3650) {
      return context.l10n.adminSettingRetentionRange;
    }
    return null;
  }

  String? _intRange(String? value, int min, int max) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed < min || parsed > max) {
      return context.l10n.adminSettingIntRange(min, max);
    }
    return null;
  }

  String? _name(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty || text.length > 80) {
      return context.l10n.adminSettingNameRequired;
    }
    return null;
  }

  String? _validate(String? value) {
    if (_SettingCard._isDecimal(_key)) return _amount(value);
    if (_key == 'price_update_hours') return _intRange(value, 0, 168);
    if (_key == 'share_message_rate_limit') return _intRange(value, 1, 200);
    if (_isText) return _name(value);
    return _days(value);
  }

  void _save() {
    if (_isKycTypes) {
      if (_types.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.adminSettingAtLeastOneKyc)),
        );
        return;
      }
      Navigator.of(context).pop(_types.toList()..sort());
      return;
    }
    if (_isBool) {
      Navigator.of(context).pop(_enabled);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final text = _controller.text.trim();
    if (_isText) {
      Navigator.of(context).pop(text);
    } else if (_SettingCard._isDecimal(_key)) {
      Navigator.of(context).pop(double.parse(text));
    } else {
      Navigator.of(context).pop(int.parse(text));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_SettingCard._title(context, widget.setting.key)),
      content: SizedBox(
        width: 360,
        child: _isKycTypes
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final type in const [
                    'national_id',
                    'kebele_id',
                    'passport',
                  ])
                    CheckboxListTile(
                      value: _types.contains(type),
                      title: Text(_SettingCard._kycLabel(context, type)),
                      contentPadding: EdgeInsets.zero,
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _types.add(type);
                          } else {
                            _types.remove(type);
                          }
                        });
                      },
                    ),
                ],
              )
            : _isBool
            ? SwitchListTile(
                key: const Key('setting-market-open-switch'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _enabled
                      ? context.l10n.marketOpen
                      : context.l10n.marketClosedTitle,
                ),
                subtitle: Text(context.l10n.adminTradeSettingsSubtitle),
                value: _enabled,
                onChanged: (value) => setState(() => _enabled = value),
              )
            : Form(
                key: _formKey,
                child: TextFormField(
                  key: const Key('setting-value-field'),
                  controller: _controller,
                  autofocus: true,
                  maxLength: _isText ? 80 : null,
                  keyboardType: _isText
                      ? TextInputType.text
                      : TextInputType.numberWithOptions(
                          decimal: _SettingCard._isDecimal(_key),
                        ),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.edit_outlined),
                  ),
                  validator: _validate,
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(context.l10n.save)),
      ],
    );
  }
}
