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

enum _LoginMode { password, otp, reset }

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _otp = TextEditingController();
  final _phoneFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  Timer? _timer;
  _LoginMode _mode = _LoginMode.password;
  bool _otpSent = false;
  bool _busy = false;
  int _attempts = 5;
  int _resendSeconds = 0;
  bool _captchaVerified = false;
  AppFailure? _error;
  String? _notice;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _switchMode(_LoginMode mode) {
    _timer?.cancel();
    setState(() {
      _mode = mode;
      _otpSent = false;
      _resendSeconds = 0;
      _error = null;
      _notice = null;
      _otp.clear();
      _newPassword.clear();
      _confirmPassword.clear();
    });
  }

  Future<void> _signInWithPassword() async {
    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .signInWithPassword(
            email: _email.text.trim(),
            password: _password.text,
          );
    } catch (error) {
      if (mounted) setState(() => _error = FailureMapper.from(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendOtp({bool reset = false}) async {
    if (!(_phoneFormKey.currentState?.validate() ?? false)) return;
    if (!_captchaVerified) {
      setState(() => _error = const ValidationFailure());
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final repository = ref.read(authRepositoryProvider);
      if (reset) {
        await repository.sendPasswordResetOtp(_phone.text.trim());
      } else {
        await repository.sendOtp(_phone.text.trim());
      }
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

  Future<void> _verifyOtp() async {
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

  Future<void> _resetPassword() async {
    if (!(_resetFormKey.currentState?.validate() ?? false)) return;
    final token = _otp.text.trim();
    if (token.length != 6) {
      setState(() => _error = const ValidationFailure());
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .resetPasswordWithOtp(
            phone: _phone.text.trim(),
            token: token,
            newPassword: _newPassword.text,
          );
      if (!mounted) return;
      setState(() {
        _mode = _LoginMode.password;
        _otpSent = false;
        _resendSeconds = 0;
        _notice = context.l10n.passwordResetSuccess;
        _password.clear();
        _otp.clear();
        _newPassword.clear();
        _confirmPassword.clear();
      });
      _timer?.cancel();
    } catch (error) {
      if (mounted) setState(() => _error = FailureMapper.from(error));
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

  String get _title => switch (_mode) {
    _LoginMode.password => context.l10n.welcomeBack,
    _LoginMode.otp =>
      _otpSent ? context.l10n.otpTitle : context.l10n.otpLoginTitle,
    _LoginMode.reset =>
      _otpSent ? context.l10n.resetPasswordTitle : context.l10n.forgotPassword,
  };

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),
                      const Center(child: BrandLogo(size: 112)),
                      const SizedBox(height: 20),
                      Text(
                        context.l10n.appTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.slogan,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: AppColors.gold,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 28),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.navy.withValues(alpha: 0.12),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _title,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _mode == _LoginMode.password
                                  ? context.l10n.slogan
                                  : _otpSent
                                  ? context.l10n.otpSentTo(_phone.text.trim())
                                  : context.l10n.loginWithOtpSubtitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.slate),
                            ),
                            const SizedBox(height: 24),
                            if (_notice != null) ...[
                              Text(
                                _notice!,
                                style: const TextStyle(color: AppColors.navy),
                              ),
                              const SizedBox(height: 12),
                            ],
                            _buildForm(context),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                failureMessage(context, _error!),
                                style: const TextStyle(color: AppColors.alert),
                              ),
                            ],
                            const SizedBox(height: 12),
                            CheckboxListTile(
                              value: _captchaVerified,
                              enabled: !_busy,
                              controlAffinity: ListTileControlAffinity.leading,
                              contentPadding: EdgeInsets.zero,
                              title: const Text("I'm not a robot"),
                              subtitle: const Text('Security verification'),
                              onChanged: (value) {
                                setState(() {
                                  _captchaVerified = value ?? false;
                                  _error = null;
                                });
                              },
                            ),
                            if (_mode == _LoginMode.password) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: _busy ? null : _signInWithGoogle,
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: AppColors.white,
                                  foregroundColor: AppColors.ink,
                                  side: const BorderSide(
                                    color: Color(0xFFD4DEEE),
                                  ),
                                ),
                                icon: const Icon(Icons.g_mobiledata),
                                label: const Text('Continue with Google'),
                              ),
                            ],
                            const SizedBox(height: 20),
                            _buildActions(context),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_mode == _LoginMode.password)
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => context.go('/register'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.white,
                          ),
                          child: Text(context.l10n.noAccount),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    if (_mode == _LoginMode.password) {
      return Form(
        key: _passwordFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: context.l10n.email,
                hintText: 'name@example.com',
                prefixIcon: const Icon(Icons.email_outlined),
              ),
              validator: (value) =>
                  validationMessage(context, Validators.email(value)),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !_busy,
              obscureText: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _signInWithPassword(),
              decoration: InputDecoration(
                labelText: context.l10n.password,
                prefixIcon: const Icon(Icons.lock_outline),
              ),
              validator: (value) =>
                  validationMessage(context, Validators.password(value)),
            ),
          ],
        ),
      );
    }

    if (_mode == _LoginMode.reset && _otpSent) {
      return Form(
        key: _resetFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _otpField(context),
            const SizedBox(height: 16),
            TextFormField(
              controller: _newPassword,
              enabled: !_busy,
              obscureText: true,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: context.l10n.newPassword,
                helperText: context.l10n.passwordMinHint,
                prefixIcon: const Icon(Icons.lock_outline),
              ),
              validator: (value) =>
                  validationMessage(context, Validators.password(value)),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmPassword,
              enabled: !_busy,
              obscureText: true,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: context.l10n.confirmPassword,
                prefixIcon: const Icon(Icons.lock_reset_outlined),
              ),
              validator: (value) {
                if (value != _newPassword.text) {
                  return context.l10n.passwordsDoNotMatch;
                }
                return validationMessage(context, Validators.password(value));
              },
            ),
          ],
        ),
      );
    }

    return Form(
      key: _phoneFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _phoneField(enabled: !_busy),
          if (_otpSent) ...[const SizedBox(height: 16), _otpField(context)],
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    if (_mode == _LoginMode.password) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton(
            onPressed: _busy ? null : _signInWithPassword,
            child: _progressOrText(context.l10n.signIn),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () {
                    setState(() => _mode = _LoginMode.otp);
                    _switchMode(_LoginMode.otp);
                  },
            child: Text(context.l10n.useOtpInstead),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () {
                    setState(() => _mode = _LoginMode.reset);
                    _switchMode(_LoginMode.reset);
                  },
            child: Text(context.l10n.forgotPassword),
          ),
        ],
      );
    }

    if (_mode == _LoginMode.reset && _otpSent) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton(
            onPressed: _busy ? null : _resetPassword,
            child: _progressOrText(context.l10n.resetPassword),
          ),
          _resendButton(reset: true),
          TextButton(
            onPressed: _busy ? null : () => _switchMode(_LoginMode.password),
            child: Text(context.l10n.backToSignIn),
          ),
        ],
      );
    }

    if (!_otpSent) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton(
            onPressed: _busy
                ? null
                : () => _sendOtp(reset: _mode == _LoginMode.reset),
            child: _progressOrText(
              _mode == _LoginMode.reset
                  ? context.l10n.sendResetOtp
                  : context.l10n.sendOtp,
            ),
          ),
          TextButton(
            onPressed: _busy ? null : () => _switchMode(_LoginMode.password),
            child: Text(context.l10n.backToSignIn),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: _busy ? null : _verifyOtp,
          child: _progressOrText(context.l10n.verify),
        ),
        _resendButton(reset: false),
        TextButton(
          onPressed: _busy ? null : () => _switchMode(_LoginMode.password),
          child: Text(context.l10n.backToSignIn),
        ),
      ],
    );
  }

  Widget _phoneField({required bool enabled}) {
    return TextFormField(
      controller: _phone,
      enabled: enabled,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.telephoneNumber],
      decoration: InputDecoration(
        labelText: context.l10n.phoneNumber,
        hintText: context.l10n.phoneExample,
        prefixIcon: const Icon(Icons.phone_outlined),
      ),
      validator: (value) => validationMessage(context, Validators.phone(value)),
    );
  }

  Widget _otpField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _otp,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
    );
  }

  Widget _resendButton({required bool reset}) {
    return TextButton(
      onPressed: _resendSeconds == 0 && !_busy
          ? () => _sendOtp(reset: reset)
          : null,
      child: Text(
        _resendSeconds > 0
            ? context.l10n.resendIn(_resendSeconds)
            : context.l10n.resend,
      ),
    );
  }

  Widget _progressOrText(String text) {
    return _busy
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(text);
  }
}
