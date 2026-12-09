import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/l10n/validation_l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/validators.dart';
import 'registration_controller.dart';

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _phoneFormKey = GlobalKey<FormState>();
  final _profileFormKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _otp = TextEditingController();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _town = TextEditingController();
  final _occupation = TextEditingController();
  final _referrer = TextEditingController();
  final _picker = ImagePicker();
  bool _consent = false;
  bool _picking = false;
  String? _photoPath;
  String? _photoError;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _otp.dispose();
    _fullName.dispose();
    _email.dispose();
    _town.dispose();
    _occupation.dispose();
    _referrer.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 95,
        maxWidth: 2200,
        maxHeight: 2200,
      );
      if (picked == null) return;
      final file = File(picked.path);
      final bytes = await file.length();
      if (bytes > 12 * 1024 * 1024) {
        setState(() => _photoError = context.l10n.photoTooLarge);
        return;
      }
      setState(() => _photoPath = picked.path);
      ref
          .read(registrationControllerProvider.notifier)
          .setPhotoPath(picked.path);
    } catch (_) {
      if (mounted)
        setState(() => _photoError = context.l10n.photoCompressionFailed);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _choosePhotoSource() async {
    final source = await showModalBottomSheet<ImageSource>(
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
    if (source != null) await _pickPhoto(source);
  }

  Future<void> _submitProfile() async {
    if (!(_profileFormKey.currentState?.validate() ?? false)) return;
    if (!_consent) {
      setState(() => _photoError = context.l10n.consentRequired);
      return;
    }
    if (_photoPath == null) {
      setState(() => _photoError = context.l10n.idPhotoRequired);
      return;
    }
    final ok = await ref
        .read(registrationControllerProvider.notifier)
        .completeRegistration(
          fullName: _fullName.text,
          email: _email.text,
          phone: _phone.text,
          town: _town.text,
          occupation: _occupation.text,
          referrerMemberNo: _referrer.text,
          idPhotoPath: _photoPath,
          consent: _consent,
        );
    if (ok && mounted) context.go('/under-review');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registrationControllerProvider);
    ref.listen(registrationControllerProvider, (previous, next) {
      if (next.step == RegistrationStep.underReview && mounted) {
        context.go('/under-review');
      }
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (state.step) {
          RegistrationStep.phone => context.l10n.register,
          RegistrationStep.otp => context.l10n.otpTitle,
          RegistrationStep.profile => context.l10n.profileTitle,
          RegistrationStep.underReview => context.l10n.underReviewTitle,
        }),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: switch (state.step) {
            RegistrationStep.phone => _phoneStep(context, state),
            RegistrationStep.otp => _profileStep(
              context,
              state,
            ), // OTP removed: go to profile
            RegistrationStep.profile => _profileStep(context, state),
            RegistrationStep.underReview => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
          },
        ),
      ),
    );
  }

  Widget _phoneStep(BuildContext context, RegistrationState state) {
    return Form(
      key: _phoneFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text(
            context.l10n.createAccount,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Create your account. After you submit your details, our team will review your documents and approve your account.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: context.l10n.email,
              prefixIcon: const Icon(Icons.email_outlined),
            ),
            validator: (value) =>
                validationMessage(context, Validators.email(value)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: context.l10n.phoneNumber,
              hintText: context.l10n.phoneExample,
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
            validator: (value) =>
                validationMessage(context, Validators.phone(value)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: context.l10n.password,
              helperText: context.l10n.passwordMinHint,
              prefixIcon: const Icon(Icons.lock_outline),
            ),
            validator: (value) =>
                validationMessage(context, Validators.password(value)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirmPassword,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: context.l10n.confirmPassword,
              prefixIcon: const Icon(Icons.lock_reset_outlined),
            ),
            validator: (value) {
              if (value != _password.text) {
                return context.l10n.passwordsDoNotMatch;
              }
              return validationMessage(context, Validators.password(value));
            },
          ),
          if (state.error != null) ...[
            const SizedBox(height: 12),
            Text(
              failureMessage(context, state.error!),
              style: const TextStyle(color: AppColors.alert),
            ),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: state.busy
                ? null
                : () {
                    if (_phoneFormKey.currentState?.validate() ?? false) {
                      ref
                          .read(registrationControllerProvider.notifier)
                          .beginSignUp(
                            email: _email.text.trim(),
                            phone: _phone.text.trim(),
                            password: _password.text,
                          );
                    }
                  },
            child: state.busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.l10n.createAccount),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.go('/login'),
            child: Text(context.l10n.alreadyMember),
          ),
        ],
      ),
    );
  }

  Widget _otpStep(BuildContext context, RegistrationState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(
          context.l10n.otpSentTo(state.phone),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _otp,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: context.l10n.enterOtp,
            counterText: '',
            prefixIcon: const Icon(Icons.password_outlined),
          ),
        ),
        Text(context.l10n.attemptsRemaining(state.attemptsLeft)),
        if (state.otpExpired) ...[
          const SizedBox(height: 8),
          Text(
            context.l10n.otpExpired,
            style: const TextStyle(color: AppColors.alert),
          ),
        ],
        if (state.error != null) ...[
          const SizedBox(height: 8),
          Text(
            failureMessage(context, state.error!),
            style: const TextStyle(color: AppColors.alert),
          ),
        ],
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: state.busy
              ? null
              : () => ref
                    .read(registrationControllerProvider.notifier)
                    .verifyOtp(_otp.text.trim()),
          child: state.busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(context.l10n.verify),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: state.resendSeconds == 0 && !state.busy
              ? ref.read(registrationControllerProvider.notifier).resendOtp
              : null,
          child: Text(
            state.resendSeconds > 0
                ? context.l10n.resendIn(state.resendSeconds)
                : context.l10n.resend,
          ),
        ),
      ],
    );
  }

  Widget _profileStep(BuildContext context, RegistrationState state) {
    return Form(
      key: _profileFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.profileTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _fullName,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: context.l10n.fullName,
              prefixIcon: const Icon(Icons.person_outline),
            ),
            validator: (value) =>
                validationMessage(context, Validators.requiredName(value)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: context.l10n.emailLabel,
              prefixIcon: const Icon(Icons.mail_outline),
            ),
            validator: (value) =>
                validationMessage(context, Validators.requiredEmail(value)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _town,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: context.l10n.town,
              prefixIcon: const Icon(Icons.location_on_outlined),
            ),
            validator: (value) =>
                validationMessage(context, Validators.required(value)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _occupation,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: context.l10n.occupation,
              prefixIcon: const Icon(Icons.work_outline),
            ),
            validator: (value) =>
                validationMessage(context, Validators.required(value)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _referrer,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: context.l10n.referrerMemberNo,
              hintText: context.l10n.memberNumberOptional,
              prefixIcon: const Icon(Icons.group_add_outlined),
            ),
            validator: (value) =>
                validationMessage(context, Validators.optionalMemberNo(value)),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.badge_outlined, color: AppColors.navy),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.idPhotoTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.idPhotoRequired,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.slate),
                  ),
                  const SizedBox(height: 12),
                  if (_photoPath != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(_photoPath!),
                        height: 160,
                        fit: BoxFit.cover,
                      ),
                    ),
                  if (_photoError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _photoError!,
                      style: const TextStyle(color: AppColors.alert),
                    ),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _picking ? null : _choosePhotoSource,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(
                      _picking
                          ? context.l10n.loading
                          : _photoPath == null
                          ? context.l10n.uploadId
                          : context.l10n.chooseGallery,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: _consent,
            onChanged: (value) => setState(() => _consent = value ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(context.l10n.consent),
          ),
          if (state.error != null)
            Text(
              failureMessage(context, state.error!),
              style: const TextStyle(color: AppColors.alert),
            ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: state.busy ? null : _submitProfile,
            child: state.busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.l10n.submit),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: state.busy
                ? null
                : () {
                    _otp.clear();
                    ref.read(registrationControllerProvider.notifier).reset();
                  },
            child: Text(context.l10n.back),
          ),
        ],
      ),
    );
  }
}
