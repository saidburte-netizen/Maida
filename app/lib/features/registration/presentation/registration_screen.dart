import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/l10n/validation_l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/validators.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/registration/domain/kyc_registration_draft.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'registration_controller.dart';
import 'registration_providers.dart';

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _phoneFormKey = GlobalKey<FormState>();
  final _profileFormKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _town = TextEditingController();
  final _occupation = TextEditingController();
  final _referrer = TextEditingController();
  final _dateOfBirth = TextEditingController();
  final _idNumber = TextEditingController();
  final _region = TextEditingController();
  final _zone = TextEditingController();
  final _woreda = TextEditingController();
  final _kebele = TextEditingController();
  final _picker = ImagePicker();
  bool _picking = false;
  bool _restoringDraft = false;
  Timer? _draftSaveTimer;
  int _profileStepIndex = 0;
  String? _frontPhotoPath;
  String? _backPhotoPath;
  DateTime? _dateOfBirthValue;
  String _gender = 'prefer_not_to_say';
  String _idType = 'fayida';
  String? _photoError;
  String? _restoreError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ref.read(authRepositoryProvider).currentUser == null) {
        return;
      }
      _restoreDraft();
    });
  }

  @override
  void dispose() {
    _draftSaveTimer?.cancel();
    _phone.dispose();
    _otp.dispose();
    _fullName.dispose();
    _email.dispose();
    _town.dispose();
    _occupation.dispose();
    _referrer.dispose();
    _dateOfBirth.dispose();
    _idNumber.dispose();
    _region.dispose();
    _zone.dispose();
    _woreda.dispose();
    _kebele.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(
    ImageSource source, {
    required KycDocumentType documentType,
  }) async {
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
      setState(() {
        if (documentType == KycDocumentType.idFront) {
          _frontPhotoPath = picked.path;
        } else {
          _backPhotoPath = picked.path;
        }
      });
      ref
          .read(registrationControllerProvider.notifier)
          .replaceKycDocument(documentType);
    } catch (_) {
      if (mounted)
        setState(() => _photoError = context.l10n.photoCompressionFailed);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _choosePhotoSource({
    required KycDocumentType documentType,
  }) async {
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
    if (source != null) {
      await _pickPhoto(source, documentType: documentType);
    }
  }

  Future<void> _submitProfile() async {
    _draftSaveTimer?.cancel();
    if (!(_profileFormKey.currentState?.validate() ?? false)) return;
    final dateOfBirth = _dateOfBirthValue;
    if (dateOfBirth == null) {
      setState(() => _photoError = context.l10n.dateOfBirthRequired);
      return;
    }
    final uploaded = ref
        .read(registrationControllerProvider)
        .uploadedKycDocuments;
    if ((_frontPhotoPath == null &&
            !uploaded.contains(KycDocumentType.idFront)) ||
        (_backPhotoPath == null &&
            !uploaded.contains(KycDocumentType.idBack))) {
      setState(() => _photoError = context.l10n.idPhotosRequired);
      return;
    }
    final controller = ref.read(registrationControllerProvider.notifier);
    final submissionId = await controller.saveKycDraft(_draftFromFields());
    if (submissionId == null || !mounted) return;
    for (final (type, path) in [
      (KycDocumentType.idFront, _frontPhotoPath),
      (KycDocumentType.idBack, _backPhotoPath),
    ]) {
      if (path == null ||
          ref
              .read(registrationControllerProvider)
              .uploadedKycDocuments
              .contains(type)) {
        continue;
      }
      final uploaded = await controller.uploadKycDocument(
        documentType: type,
        localPath: path,
      );
      if (!uploaded || !mounted) return;
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.kycDraftSaved)));
    }
  }

  Future<void> _restoreDraft() async {
    if (_restoringDraft) return;
    setState(() => _restoringDraft = true);
    try {
      final saved = await ref
          .read(registrationRepositoryProvider)
          .fetchLatestKycDraft();
      if (!mounted) return;
      if (saved == null) {
        setState(() => _restoreError = null);
        return;
      }
      final draft = saved.draft;
      setState(() {
        _fullName.text = draft.fullName;
        _email.text = draft.email ?? '';
        _town.text = draft.town;
        _occupation.text = draft.occupation;
        _dateOfBirthValue = draft.dateOfBirth;
        _dateOfBirth.text = draft.dateOfBirth == null
            ? ''
            : _formatDateValue(draft.dateOfBirth!);
        _gender = draft.gender;
        _idType = draft.idType;
        _idNumber.text = draft.idNumber;
        _region.text = draft.region;
        _zone.text = draft.zone;
        _woreda.text = draft.woreda;
        _kebele.text = draft.kebele ?? '';
        _referrer.text = draft.referrerMemberNo ?? '';
        _restoreError = null;
      });
      ref
          .read(registrationControllerProvider.notifier)
          .restoreKycDraft(
            submissionId: saved.submissionId,
            uploadedDocuments: saved.uploadedDocuments,
          );
    } catch (error) {
      if (mounted) {
        setState(
          () => _restoreError = failureMessage(
            context,
            FailureMapper.from(error),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _restoringDraft = false);
    }
  }

  String _formatDateValue(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  KycRegistrationDraft _draftFromFields() => KycRegistrationDraft(
    fullName: _fullName.text.trim(),
    email: _email.text.trim().isEmpty ? null : _email.text.trim(),
    town: _town.text.trim(),
    occupation: _occupation.text.trim(),
    dateOfBirth: _dateOfBirthValue,
    gender: _gender,
    idType: _idType,
    idNumber: _idNumber.text.trim(),
    region: _region.text.trim(),
    zone: _zone.text.trim(),
    woreda: _woreda.text.trim(),
    kebele: _kebele.text.trim().isEmpty ? null : _kebele.text.trim(),
    referrerMemberNo: _referrer.text.trim().isEmpty
        ? null
        : _referrer.text.trim(),
  );

  Future<void> _advanceProfileStep() async {
    if (_restoringDraft ||
        !(_profileFormKey.currentState?.validate() ?? false)) {
      return;
    }
    _draftSaveTimer?.cancel();
    if (_profileStepIndex == 2) {
      final uploaded = ref
          .read(registrationControllerProvider)
          .uploadedKycDocuments;
      if ((_frontPhotoPath == null &&
              !uploaded.contains(KycDocumentType.idFront)) ||
          (_backPhotoPath == null &&
              !uploaded.contains(KycDocumentType.idBack))) {
        setState(() => _photoError = context.l10n.idPhotosRequired);
        return;
      }
    }
    final controller = ref.read(registrationControllerProvider.notifier);
    final submissionId = await controller.saveKycDraft(_draftFromFields());
    if (submissionId == null || !mounted) return;
    if (_profileStepIndex == 2) {
      for (final (type, path) in [
        (KycDocumentType.idFront, _frontPhotoPath),
        (KycDocumentType.idBack, _backPhotoPath),
      ]) {
        if (path == null ||
            ref
                .read(registrationControllerProvider)
                .uploadedKycDocuments
                .contains(type)) {
          continue;
        }
        final success = await controller.uploadKycDocument(
          documentType: type,
          localPath: path,
        );
        if (!success || !mounted) return;
      }
    }
    if (mounted) setState(() => _profileStepIndex++);
  }

  void _scheduleDraftSave() {
    if (_restoringDraft) return;
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      final state = ref.read(registrationControllerProvider);
      if (state.step != RegistrationStep.profile) return;
      if (state.busy) {
        _scheduleDraftSave();
        return;
      }
      unawaited(
        ref
            .read(registrationControllerProvider.notifier)
            .saveKycDraft(_draftFromFields())
            .then<void>((_) {}),
      );
    });
  }

  void _goToPreviousProfileStep() {
    _draftSaveTimer?.cancel();
    if (_profileStepIndex > 0) {
      setState(() => _profileStepIndex--);
      return;
    }
    _otp.clear();
    ref.read(registrationControllerProvider.notifier).reset();
  }

  Future<void> _chooseDateOfBirth() async {
    final today = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _dateOfBirthValue ?? DateTime(today.year - 18),
      firstDate: DateTime(1900),
      lastDate: DateTime(today.year - 18, today.month, today.day),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _dateOfBirthValue = selected;
      _dateOfBirth.text =
          '${selected.year.toString().padLeft(4, '0')}-'
          '${selected.month.toString().padLeft(2, '0')}-'
          '${selected.day.toString().padLeft(2, '0')}';
    });
    _scheduleDraftSave();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registrationControllerProvider);
    final activeStep = switch (state.step) {
      RegistrationStep.phone => 0,
      RegistrationStep.otp => 1,
      RegistrationStep.profile || RegistrationStep.underReview => 2,
    };
    ref.listen(registrationControllerProvider, (previous, next) {
      if (next.step == RegistrationStep.underReview && mounted) {
        context.go('/under-review');
      }
    });
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Text(switch (state.step) {
          RegistrationStep.phone => context.l10n.register,
          RegistrationStep.otp => context.l10n.otpTitle,
          RegistrationStep.profile => context.l10n.profileTitle,
          RegistrationStep.underReview => context.l10n.underReviewTitle,
        }),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Row(
              children: [
                for (var index = 0; index < 3; index++)
                  Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: index <= activeStep
                            ? AppColors.gold
                            : AppColors.white.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: BrandedPageBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: switch (state.step) {
                  RegistrationStep.phone => _phoneStep(context, state),
                  RegistrationStep.otp => _otpStep(context, state),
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
          ),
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
            context.l10n.slogan,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: 24),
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
          if (state.error != null) ...[
            const SizedBox(height: 12),
            Text(
              failureMessage(context, state.error!),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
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
                          .sendOtp(_phone.text.trim());
                    }
                  },
            child: state.busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.l10n.sendOtp),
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
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
          ),
        ],
        if (state.error != null) ...[
          const SizedBox(height: 8),
          Text(
            failureMessage(context, state.error!),
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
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
    final title = switch (_profileStepIndex) {
      0 => context.l10n.registrationStepPersonal,
      1 => context.l10n.registrationStepAddress,
      2 => context.l10n.registrationStepIdentity,
      _ => context.l10n.registrationStepReview,
    };
    return Form(
      key: _profileFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var index = 0; index < 4; index++)
                Expanded(
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: index <= _profileStepIndex
                          ? AppColors.gold
                          : AppColors.gold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          if (_restoreError != null) ...[
            Text(
              _restoreError!,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
            ),
            TextButton(
              onPressed: _restoringDraft ? null : _restoreDraft,
              child: Text(context.l10n.tryAgain),
            ),
          ],
          if (_restoringDraft) const LinearProgressIndicator(),
          switch (_profileStepIndex) {
            0 => _personalFields(context, state),
            1 => _addressFields(context),
            2 => _identityFields(context, state),
            _ => _reviewFields(context, state),
          },
          if (state.error != null)
            Text(
              failureMessage(context, state.error!),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: state.busy || _restoringDraft
                ? null
                : _profileStepIndex == 3
                ? _submitProfile
                : _advanceProfileStep,
            child: state.busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _profileStepIndex == 3
                        ? context.l10n.saveKycDraft
                        : context.l10n.next,
                  ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: state.busy || _restoringDraft
                ? null
                : _goToPreviousProfileStep,
            child: Text(context.l10n.back),
          ),
        ],
      ),
    );
  }

  Widget _personalFields(BuildContext context, RegistrationState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.phone.isNotEmpty) ...[
          TextFormField(
            initialValue: state.phone,
            readOnly: true,
            decoration: InputDecoration(
              labelText: context.l10n.phoneNumber,
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextFormField(
          controller: _fullName,
          onChanged: (_) => _scheduleDraftSave(),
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
          onChanged: (_) => _scheduleDraftSave(),
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: context.l10n.emailLabel,
            prefixIcon: const Icon(Icons.mail_outline),
          ),
          validator: (value) => validationMessage(
            context,
            Validators.required(value) ?? Validators.email(value),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _dateOfBirth,
          readOnly: true,
          onTap: _chooseDateOfBirth,
          decoration: InputDecoration(
            labelText: context.l10n.dateOfBirth,
            prefixIcon: const Icon(Icons.calendar_today_outlined),
          ),
          validator: (value) => value == null || value.isEmpty
              ? context.l10n.dateOfBirthRequired
              : null,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _gender,
          decoration: InputDecoration(
            labelText: context.l10n.gender,
            prefixIcon: const Icon(Icons.person_outline),
          ),
          items: [
            DropdownMenuItem(
              value: 'female',
              child: Text(context.l10n.genderFemale),
            ),
            DropdownMenuItem(
              value: 'male',
              child: Text(context.l10n.genderMale),
            ),
            DropdownMenuItem(
              value: 'other',
              child: Text(context.l10n.genderOther),
            ),
            DropdownMenuItem(
              value: 'prefer_not_to_say',
              child: Text(context.l10n.genderPreferNotToSay),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() => _gender = value);
              _scheduleDraftSave();
            }
          },
        ),
      ],
    );
  }

  Widget _addressFields(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        TextFormField(
          controller: _town,
          onChanged: (_) => _scheduleDraftSave(),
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
          controller: _region,
          onChanged: (_) => _scheduleDraftSave(),
          decoration: InputDecoration(
            labelText: context.l10n.region,
            prefixIcon: const Icon(Icons.map_outlined),
          ),
          validator: (value) =>
              validationMessage(context, Validators.required(value)),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _zone,
          onChanged: (_) => _scheduleDraftSave(),
          decoration: InputDecoration(
            labelText: context.l10n.zone,
            prefixIcon: const Icon(Icons.location_city_outlined),
          ),
          validator: (value) =>
              validationMessage(context, Validators.required(value)),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _woreda,
          onChanged: (_) => _scheduleDraftSave(),
          decoration: InputDecoration(
            labelText: context.l10n.woreda,
            prefixIcon: const Icon(Icons.location_on_outlined),
          ),
          validator: (value) =>
              validationMessage(context, Validators.required(value)),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _kebele,
          onChanged: (_) => _scheduleDraftSave(),
          decoration: InputDecoration(
            labelText: context.l10n.kebeleOptional,
            prefixIcon: const Icon(Icons.home_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _occupation,
          onChanged: (_) => _scheduleDraftSave(),
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: context.l10n.occupation,
            prefixIcon: const Icon(Icons.work_outline),
          ),
          validator: (value) =>
              validationMessage(context, Validators.required(value)),
        ),
        const SizedBox(height: 12),
        const SizedBox(height: 12),
        TextFormField(
          controller: _referrer,
          onChanged: (_) => _scheduleDraftSave(),
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: context.l10n.referrerMemberNo,
            hintText: context.l10n.memberNumberOptional,
            prefixIcon: const Icon(Icons.group_add_outlined),
          ),
          validator: (value) =>
              validationMessage(context, Validators.optionalMemberNo(value)),
        ),
      ],
    );
  }

  Widget _identityFields(BuildContext context, RegistrationState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          value: _idType,
          decoration: InputDecoration(
            labelText: context.l10n.idType,
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
          items: [
            DropdownMenuItem(
              value: 'fayida',
              child: Text(context.l10n.idTypeFayida),
            ),
            DropdownMenuItem(
              value: 'kebele',
              child: Text(context.l10n.idTypeKebele),
            ),
            DropdownMenuItem(
              value: 'passport',
              child: Text(context.l10n.idTypePassport),
            ),
            DropdownMenuItem(
              value: 'drivers_license',
              child: Text(context.l10n.idTypeDriversLicense),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() => _idType = value);
              _scheduleDraftSave();
            }
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _idNumber,
          onChanged: (_) => _scheduleDraftSave(),
          decoration: InputDecoration(
            labelText: context.l10n.idNumber,
            prefixIcon: const Icon(Icons.numbers_outlined),
          ),
          validator: (value) =>
              validationMessage(context, Validators.required(value)),
        ),
        const SizedBox(height: 12),
        _documentCard(
          context,
          title: context.l10n.idFront,
          photoPath: _frontPhotoPath,
          documentType: KycDocumentType.idFront,
          uploaded: state.uploadedKycDocuments.contains(
            KycDocumentType.idFront,
          ),
        ),
        const SizedBox(height: 12),
        _documentCard(
          context,
          title: context.l10n.idBack,
          photoPath: _backPhotoPath,
          documentType: KycDocumentType.idBack,
          uploaded: state.uploadedKycDocuments.contains(KycDocumentType.idBack),
        ),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.face_retouching_off,
              color: AppColors.alert,
            ),
            title: Text(context.l10n.livenessUnavailableTitle),
            subtitle: Text(context.l10n.livenessUnavailableBody),
          ),
        ),
        if (_photoError != null)
          Text(
            _photoError!,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
          ),
      ],
    );
  }

  Widget _reviewFields(BuildContext context, RegistrationState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _summaryRow(context.l10n.phoneNumber, state.phone),
        _summaryRow(context.l10n.fullName, _fullName.text),
        _summaryRow(context.l10n.emailLabel, _email.text),
        _summaryRow(context.l10n.dateOfBirth, _dateOfBirth.text),
        _summaryRow(context.l10n.gender, _genderLabel(context)),
        _summaryRow(context.l10n.town, _town.text),
        _summaryRow(context.l10n.region, _region.text),
        _summaryRow(context.l10n.zone, _zone.text),
        _summaryRow(context.l10n.woreda, _woreda.text),
        _summaryRow(context.l10n.kebeleOptional, _kebele.text),
        _summaryRow(context.l10n.occupation, _occupation.text),
        _summaryRow(context.l10n.idType, _idTypeLabel(context)),
        _summaryRow(context.l10n.idNumber, _idNumber.text),
        _summaryRow(context.l10n.referrerMemberNo, _referrer.text),
        const SizedBox(height: 12),
        _documentPreview(
          context,
          context.l10n.idFront,
          _frontPhotoPath,
          uploaded: state.uploadedKycDocuments.contains(
            KycDocumentType.idFront,
          ),
        ),
        const SizedBox(height: 12),
        _documentPreview(
          context,
          context.l10n.idBack,
          _backPhotoPath,
          uploaded: state.uploadedKycDocuments.contains(KycDocumentType.idBack),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.face_retouching_off,
              color: AppColors.alert,
            ),
            title: Text(context.l10n.livenessUnavailableTitle),
            subtitle: Text(context.l10n.livenessUnavailableBody),
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value.isEmpty ? '-' : value, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }

  String _genderLabel(BuildContext context) => switch (_gender) {
    'female' => context.l10n.genderFemale,
    'male' => context.l10n.genderMale,
    'other' => context.l10n.genderOther,
    _ => context.l10n.genderPreferNotToSay,
  };

  String _idTypeLabel(BuildContext context) => switch (_idType) {
    'kebele' => context.l10n.idTypeKebele,
    'passport' => context.l10n.idTypePassport,
    'drivers_license' => context.l10n.idTypeDriversLicense,
    _ => context.l10n.idTypeFayida,
  };

  Widget _documentPreview(
    BuildContext context,
    String title,
    String? path, {
    required bool uploaded,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (uploaded && path == null) ...[
              const SizedBox(height: 8),
              Chip(label: Text(context.l10n.kycDocumentUploaded)),
            ],
            if (path != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(path), height: 160, fit: BoxFit.cover),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _documentCard(
    BuildContext context, {
    required String title,
    required String? photoPath,
    required KycDocumentType documentType,
    required bool uploaded,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (uploaded && photoPath == null) ...[
              const SizedBox(height: 8),
              Chip(label: Text(context.l10n.kycDocumentUploaded)),
            ],
            const SizedBox(height: 8),
            if (photoPath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(photoPath),
                  height: 160,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _picking
                  ? null
                  : () => _choosePhotoSource(documentType: documentType),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(
                _picking
                    ? context.l10n.loading
                    : photoPath == null
                    ? context.l10n.uploadId
                    : context.l10n.chooseGallery,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
