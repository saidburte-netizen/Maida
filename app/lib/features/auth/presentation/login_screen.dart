import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/l10n/validation_l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/validators.dart';
import 'package:maida_sacco/core/widgets/brand_logo.dart';
import 'auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _phoneFormKey = GlobalKey<FormState>();
  Timer? _timer;
  bool _otpSent = false;
  bool _busy = false;
  int _attempts = 5;
  int _resendSeconds = 0;
  bool _captchaVerified = false;
  AppFailure? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!(_phoneFormKey.currentState?.validate() ?? false)) return;
    if (!_captchaVerified) {
      setState(() => _error = const ValidationFailure());
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendOtp(_phone.text.trim());
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _attempts = 5;
        _resendSeconds = 60;
      });
      _startTimer();
    } catch (error) {
      if (mounted) setState(() => _error = FailureMapper.from(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (!_captchaVerified) {
      setState(() => _error = const ValidationFailure());
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } catch (error) {
      if (mounted) setState(() => _error = FailureMapper.from(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    final token = _otp.text.trim();
    if (token.length != 6) {
      setState(() => _error = const ValidationFailure());
      return;
    }
    if (_attempts <= 0) {
      setState(() => _error = const RateLimitedFailure());
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .verifyOtp(_phone.text.trim(), token);
    } catch (error) {
      if (mounted) {
        setState(() {
          _attempts = (_attempts - 1).clamp(0, 5);
          _error = FailureMapper.from(error);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _resendSeconds = (_resendSeconds - 1).clamp(0, 60));
      if (_resendSeconds == 0) timer.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navyDeep,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 8),
                const BrandLogo(size: 112),
                const SizedBox(height: 12),
                Text(
                  context.l10n.appTitle,
                  style: Theme.of(
                    context,
                  ).textTheme.headlineLarge?.copyWith(color: AppColors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.slogan,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: AppColors.gold),
                ),
                const SizedBox(height: 24),
                Material(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(28),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _phoneFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _otpSent
                                ? context.l10n.otpTitle
                                : context.l10n.welcomeBack,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _otpSent
                                ? context.l10n.otpSentTo(_phone.text.trim())
                                : context.l10n.slogan,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.slate),
                          ),
                          const SizedBox(height: 28),
                          TextFormField(
                            controller: _phone,
                            enabled: !_otpSent && !_busy,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [
                              AutofillHints.telephoneNumber,
                            ],
                            decoration: InputDecoration(
                              labelText: context.l10n.phoneNumber,
                              hintText: context.l10n.phoneExample,
                              prefixIcon: const Icon(Icons.phone_outlined),
                            ),
                            validator: (value) => validationMessage(
                              context,
                              Validators.phone(value),
                            ),
                          ),
                          if (_otpSent) ...[
                            const SizedBox(height: 16),
                            TextField(
                              controller: _otp,
                              enabled: !_busy,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: InputDecoration(
                                labelText: context.l10n.enterOtp,
                                counterText: '',
                                prefixIcon: const Icon(Icons.password_outlined),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.l10n.attemptsRemaining(_attempts),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              failureMessage(context, _error!),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.alert),
                            ),
                          ],
                          const SizedBox(height: 20),
                          CheckboxListTile(
                            value: _captchaVerified,
                            enabled: !_busy,
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            title: Text(context.l10n.captchaPrompt),
                            subtitle: Text(context.l10n.captchaSubtitle),
                            onChanged: (value) {
                              setState(() {
                                _captchaVerified = value ?? false;
                                _error = null;
                              });
                            },
                          ),
                          const SizedBox(height: 12),
                          if (!_otpSent)
                            ElevatedButton(
                              onPressed: _busy ? null : _sendOtp,
                              child: _busy
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(context.l10n.sendOtp),
                            )
                          else ...[
                            ElevatedButton(
                              onPressed: _busy ? null : _verify,
                              child: _busy
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(context.l10n.verify),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _resendSeconds == 0 && !_busy
                                  ? _sendOtp
                                  : null,
                              child: Text(
                                _resendSeconds > 0
                                    ? context.l10n.resendIn(_resendSeconds)
                                    : context.l10n.resend,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _signInWithGoogle,
                            icon: const Icon(Icons.g_mobiledata),
                            label: Text(context.l10n.continueWithGoogle),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => context.go('/register'),
                            child: Text(context.l10n.noAccount),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
