import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/features/settings/presentation/settings_controller.dart';

class LanguagePickerScreen extends ConsumerStatefulWidget {
  const LanguagePickerScreen({super.key});

  @override
  ConsumerState<LanguagePickerScreen> createState() =>
      _LanguagePickerScreenState();
}

class _LanguagePickerScreenState extends ConsumerState<LanguagePickerScreen> {
  String _selected = 'en';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _selected =
        ref.read(settingsControllerProvider).valueOrNull?.locale.languageCode ??
        'en';
  }

  Future<void> _continue() async {
    setState(() => _busy = true);
    await ref
        .read(settingsControllerProvider.notifier)
        .setLanguage(Locale(_selected));
    if (!mounted) return;
    final settings = ref.read(settingsControllerProvider).valueOrNull;
    context.go(settings?.onboardingSeen == true ? '/login' : '/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final options = <({String code, String label})>[
      (code: 'en', label: context.l10n.english),
      (code: 'am', label: context.l10n.amharic),
      (code: 'om', label: context.l10n.oromo),
    ];
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              Image.asset('assets/branding/maida_logo.png', height: 92),
              const SizedBox(height: 24),
              Text(
                context.l10n.languageTitle,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.languageSubtitle,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.slate),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ...options.map(
                (option) => Card(
                  child: RadioListTile<String>(
                    value: option.code,
                    groupValue: _selected,
                    onChanged: (value) =>
                        setState(() => _selected = value ?? 'en'),
                    title: Text(option.label),
                    secondary: option.code == _selected
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.success,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _busy ? null : _continue,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(context.l10n.continueLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
