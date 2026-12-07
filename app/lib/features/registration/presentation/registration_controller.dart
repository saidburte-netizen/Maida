import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/utils/image_compressor.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/registration/domain/kyc_registration_draft.dart';
import 'package:maida_sacco/features/registration/domain/registration_input.dart';
import 'registration_providers.dart';

enum RegistrationStep { phone, otp, profile, underReview }

class RegistrationState {
  const RegistrationState({
    this.step = RegistrationStep.phone,
    this.phone = '',
    this.attemptsLeft = 5,
    this.resendSeconds = 0,
    this.otpExpired = false,
    this.busy = false,
    this.error,
    this.idPhotoPath,
    this.uploadedPhotoPath,
    this.kycSubmissionId,
    this.uploadedKycDocuments = const {},
    this.pendingKycDocumentIds = const {},
    this.kycSubmissionIdempotencyKey,
  });

  final RegistrationStep step;
  final String phone;
  final int attemptsLeft;
  final int resendSeconds;
  final bool otpExpired;
  final bool busy;
  final AppFailure? error;
  final String? idPhotoPath;
  final String? uploadedPhotoPath;
  final String? kycSubmissionId;
  final Set<KycDocumentType> uploadedKycDocuments;
  final Map<KycDocumentType, String> pendingKycDocumentIds;
  final String? kycSubmissionIdempotencyKey;

  RegistrationState copyWith({
    RegistrationStep? step,
    String? phone,
    int? attemptsLeft,
    int? resendSeconds,
    bool? otpExpired,
    bool? busy,
    AppFailure? error,
    bool clearError = false,
    String? idPhotoPath,
    String? uploadedPhotoPath,
    String? kycSubmissionId,
    Set<KycDocumentType>? uploadedKycDocuments,
    Map<KycDocumentType, String>? pendingKycDocumentIds,
    String? kycSubmissionIdempotencyKey,
  }) {
    return RegistrationState(
      step: step ?? this.step,
      phone: phone ?? this.phone,
      attemptsLeft: attemptsLeft ?? this.attemptsLeft,
      resendSeconds: resendSeconds ?? this.resendSeconds,
      otpExpired: otpExpired ?? this.otpExpired,
      busy: busy ?? this.busy,
      error: clearError ? null : error ?? this.error,
      idPhotoPath: idPhotoPath ?? this.idPhotoPath,
      uploadedPhotoPath: uploadedPhotoPath ?? this.uploadedPhotoPath,
      kycSubmissionId: kycSubmissionId ?? this.kycSubmissionId,
      uploadedKycDocuments: uploadedKycDocuments ?? this.uploadedKycDocuments,
      pendingKycDocumentIds:
          pendingKycDocumentIds ?? this.pendingKycDocumentIds,
      kycSubmissionIdempotencyKey:
          kycSubmissionIdempotencyKey ?? this.kycSubmissionIdempotencyKey,
    );
  }
}

final registrationControllerProvider =
    AutoDisposeNotifierProvider<RegistrationController, RegistrationState>(
      RegistrationController.new,
    );

class RegistrationController extends AutoDisposeNotifier<RegistrationState> {
  Timer? _timer;
  DateTime? _otpSentAt;

  @override
  RegistrationState build() {
    ref.onDispose(() => _timer?.cancel());
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return const RegistrationState();
    return RegistrationState(
      step: RegistrationStep.profile,
      phone: user.phone ?? '',
    );
  }

  Future<void> sendOtp(String phone) async {
    state = state.copyWith(busy: true, clearError: true, phone: phone);
    try {
      await ref.read(authRepositoryProvider).sendOtp(phone);
      _otpSentAt = DateTime.now();
      state = state.copyWith(
        step: RegistrationStep.otp,
        busy: false,
        attemptsLeft: 5,
        resendSeconds: 60,
        otpExpired: false,
      );
      _startTimer();
    } catch (error) {
      state = state.copyWith(busy: false, error: FailureMapper.from(error));
    }
  }

  Future<void> resendOtp() async {
    if (state.resendSeconds > 0) return;
    await sendOtp(state.phone);
  }

  Future<void> verifyOtp(String token) async {
    if (state.attemptsLeft <= 0) {
      state = state.copyWith(error: const RateLimitedFailure());
      return;
    }
    if (_otpSentAt != null &&
        DateTime.now().difference(_otpSentAt!) > const Duration(minutes: 5)) {
      state = state.copyWith(
        otpExpired: true,
        error: const ValidationFailure(),
      );
      return;
    }
    state = state.copyWith(busy: true, clearError: true);
    try {
      await ref.read(authRepositoryProvider).verifyOtp(state.phone, token);
      _timer?.cancel();
      state = state.copyWith(
        step: RegistrationStep.profile,
        busy: false,
        resendSeconds: 0,
      );
    } catch (error) {
      final attempts = state.attemptsLeft - 1;
      state = state.copyWith(
        busy: false,
        attemptsLeft: attempts < 0 ? 0 : attempts,
        error: FailureMapper.from(error),
      );
    }
  }

  void setPhotoPath(String? path) {
    state = state.copyWith(idPhotoPath: path);
  }

  Future<String?> saveKycDraft(KycRegistrationDraft draft) async {
    if (state.busy) return null;
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) {
      state = state.copyWith(error: const UnauthorizedFailure());
      return null;
    }
    state = state.copyWith(busy: true, clearError: true);
    try {
      final submissionId = await ref
          .read(registrationRepositoryProvider)
          .saveKycDraft(draft: draft);
      state = state.copyWith(
        busy: false,
        kycSubmissionId: submissionId,
        uploadedKycDocuments: const {},
        pendingKycDocumentIds: const {},
        kycSubmissionIdempotencyKey: Idempotency.next(),
      );
      return submissionId;
    } catch (error) {
      state = state.copyWith(busy: false, error: FailureMapper.from(error));
      return null;
    }
  }

  Future<bool> uploadKycDocument({
    required KycDocumentType documentType,
    required String localPath,
    Map<String, dynamic>? livenessMetadata,
  }) async {
    final user = ref.read(authRepositoryProvider).currentUser;
    final submissionId = state.kycSubmissionId;
    if (user == null || submissionId == null) {
      state = state.copyWith(error: const UnauthorizedFailure());
      return false;
    }
    if (state.busy) return false;
    final documentId =
        state.pendingKycDocumentIds[documentType] ?? Idempotency.next();
    state = state.copyWith(
      busy: true,
      clearError: true,
      uploadedKycDocuments: state.uploadedKycDocuments
          .where((uploaded) => uploaded != documentType)
          .toSet(),
      pendingKycDocumentIds: {
        ...state.pendingKycDocumentIds,
        documentType: documentId,
      },
    );
    try {
      final bytes = await _readPhoto(localPath);
      await ref
          .read(registrationRepositoryProvider)
          .uploadKycDocument(
            userId: user.id,
            submissionId: submissionId,
            documentType: documentType,
            documentId: documentId,
            bytes: bytes,
            livenessMetadata: livenessMetadata,
          );
      final pendingIds = Map<KycDocumentType, String>.of(
        state.pendingKycDocumentIds,
      )..remove(documentType);
      state = state.copyWith(
        busy: false,
        uploadedKycDocuments: {...state.uploadedKycDocuments, documentType},
        pendingKycDocumentIds: pendingIds,
      );
      return true;
    } catch (error) {
      state = state.copyWith(busy: false, error: FailureMapper.from(error));
      return false;
    }
  }

  Future<bool> submitKycRegistration({required bool consent}) async {
    if (state.busy) return false;
    const requiredDocuments = KycDocumentType.values;
    final submissionId = state.kycSubmissionId;
    final idempotencyKey = state.kycSubmissionIdempotencyKey;
    if (!consent ||
        submissionId == null ||
        idempotencyKey == null ||
        !requiredDocuments.every(state.uploadedKycDocuments.contains)) {
      state = state.copyWith(error: const ValidationFailure());
      return false;
    }
    state = state.copyWith(busy: true, clearError: true);
    try {
      await ref
          .read(registrationRepositoryProvider)
          .submitKycRegistration(
            submissionId: submissionId,
            idempotencyKey: idempotencyKey,
            consentVersion: 'privacy-v1',
          );
      state = state.copyWith(step: RegistrationStep.underReview, busy: false);
      return true;
    } catch (error) {
      state = state.copyWith(busy: false, error: FailureMapper.from(error));
      return false;
    }
  }

  Future<bool> completeRegistration({
    required String fullName,
    required String? email,
    required String town,
    required String occupation,
    required String? referrerMemberNo,
    required String? idPhotoPath,
    required bool consent,
  }) async {
    if (!consent) {
      state = state.copyWith(error: const ValidationFailure());
      return false;
    }
    if (idPhotoPath == null || idPhotoPath.isEmpty) {
      state = state.copyWith(error: const ValidationFailure());
      return false;
    }
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) {
      state = state.copyWith(error: const UnauthorizedFailure());
      return false;
    }
    state = state.copyWith(busy: true, clearError: true);
    try {
      final bytes = await _readPhoto(idPhotoPath);
      final repository = ref.read(registrationRepositoryProvider);
      final uploadedPath =
          state.uploadedPhotoPath ??
          await repository.uploadIdPhoto(userId: user.id, bytes: bytes);
      await repository.completeRegistration(
        input: RegistrationInput(
          fullName: fullName.trim(),
          email: _emptyToNull(email),
          town: town.trim(),
          occupation: occupation.trim(),
          referrerMemberNo: _emptyToNull(referrerMemberNo),
        ),
        idPhotoPath: uploadedPath,
      );
      ref.invalidate(profileProvider);
      state = state.copyWith(
        step: RegistrationStep.underReview,
        busy: false,
        uploadedPhotoPath: uploadedPath,
      );
      return true;
    } catch (error) {
      state = state.copyWith(busy: false, error: FailureMapper.from(error));
      return false;
    }
  }

  Future<void> refreshProfile() async {
    ref.invalidate(profileProvider);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final seconds = state.resendSeconds - 1;
      final expired =
          _otpSentAt != null &&
          DateTime.now().difference(_otpSentAt!) > const Duration(minutes: 5);
      state = state.copyWith(
        resendSeconds: seconds < 0 ? 0 : seconds,
        otpExpired: expired,
      );
      if (seconds <= 0 && expired) timer.cancel();
    });
  }

  static String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static Future<Uint8List> _readPhoto(String path) async {
    final original = await File(path).readAsBytes();
    return IdPhotoCompressor.compress(original);
  }

  void reset() {
    _timer?.cancel();
    _otpSentAt = null;
    state = const RegistrationState();
  }

  // Kept so callers can create a stable key once per submission intent.
  String newIntentKey() => Idempotency.next();
}
