import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/image_compressor.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/kyc/domain/kyc_models.dart';
import 'package:maida_sacco/features/kyc/presentation/kyc_providers.dart';

class KycScreen extends ConsumerStatefulWidget {
  const KycScreen({super.key});

  @override
  ConsumerState<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends ConsumerState<KycScreen> {
  static const _pendingTypeKey = 'kyc.pendingType';
  static const _pendingPathKey = 'kyc.pendingPath';

  final _picker = ImagePicker();
  bool _busy = false;
  String? _pendingType;
  String? _pendingPath;
  String? _notice;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPending();
  }

  Future<void> _loadPending() async {
    final prefs = await SharedPreferences.getInstance();
    final type = prefs.getString(_pendingTypeKey);
    final path = prefs.getString(_pendingPathKey);
    if (!mounted) return;
    setState(() {
      _pendingType = type;
      _pendingPath = path;
    });
    if (type != null &&
        path != null &&
        File(path).existsSync() &&
        !ref.read(isOfflineProvider)) {
      await _uploadFile(type, path);
    }
  }

  Future<void> _startUpload() async {
    final type = await _chooseType();
    if (type == null || !mounted) return;
    final source = await _chooseSource();
    if (source == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 95,
        maxWidth: 2400,
        maxHeight: 2400,
      );
      if (picked == null) return;
      await _uploadFile(type, picked.path);
    } catch (error) {
      if (mounted) {
        setState(() => _error = failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _uploadFile(String type, String path) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await _readCompressed(path);
      if (ref.read(isOfflineProvider)) {
        await _savePending(type, path);
        if (mounted) {
          setState(() => _notice = context.l10n.kycSavedOffline);
        }
        return;
      }
      await ref
          .read(kycRepositoryProvider)
          .submit(docType: type, bytes: bytes);
      await _clearPending();
      ref.invalidate(myKycDocumentsProvider);
      if (mounted) {
        setState(() => _notice = context.l10n.kycUploaded);
      }
    } catch (error) {
      await _savePending(type, path);
      if (mounted) {
        setState(() {
          _error = failureMessage(context, FailureMapper.from(error));
          _notice = context.l10n.kycSavedOffline;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _savePending(String type, String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingTypeKey, type);
    await prefs.setString(_pendingPathKey, path);
    if (mounted) {
      setState(() {
        _pendingType = type;
        _pendingPath = path;
      });
    }
  }

  Future<void> _clearPending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingTypeKey);
    await prefs.remove(_pendingPathKey);
    if (mounted) {
      setState(() {
        _pendingType = null;
        _pendingPath = null;
      });
    }
  }

  Future<void> _retryPending() async {
    final type = _pendingType;
    final path = _pendingPath;
    if (type == null || path == null) return;
    await _uploadFile(type, path);
  }

  Future<String?> _chooseType() async {
    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.kycChooseType),
        children: [
          for (final type in kycDocumentTypes)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(type),
              child: Text(kycDocumentLabel(context, type)),
            ),
        ],
      ),
    );
  }

  Future<ImageSource?> _chooseSource() async {
    return showModalBottomSheet<ImageSource>(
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
  }

  static Future<Uint8List> _readCompressed(String path) async {
    final original = await File(path).readAsBytes();
    return IdPhotoCompressor.compress(original);
  }

  @override
  Widget build(BuildContext context) {
    final docs = ref.watch(myKycDocumentsProvider);
    final offline = ref.watch(isOfflineProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.kycTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _startUpload,
        icon: _busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add_a_photo_outlined),
        label: Text(context.l10n.kycAddDocument),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            if (_notice != null)
              MaterialBanner(
                content: Text(_notice!),
                actions: [
                  TextButton(
                    onPressed: () => setState(() => _notice = null),
                    child: Text(context.l10n.done),
                  ),
                ],
              ),
            if (_error != null)
              MaterialBanner(
                content: Text(_error!),
                backgroundColor: const Color(0xFFFFF1F0),
                actions: [
                  TextButton(
                    onPressed: () => setState(() => _error = null),
                    child: Text(context.l10n.done),
                  ),
                ],
              ),
            if (_pendingPath != null)
              Card(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: ListTile(
                  leading: const Icon(Icons.cloud_upload_outlined),
                  title: Text(context.l10n.kycPendingUpload),
                  subtitle: Text(
                    _pendingType == null
                        ? context.l10n.kycSavedOffline
                        : kycDocumentLabel(context, _pendingType!),
                  ),
                  trailing: TextButton(
                    onPressed: _busy || offline ? null : _retryPending,
                    child: Text(context.l10n.retry),
                  ),
                ),
              ),
            Expanded(
              child: docs.when(
                data: (items) => RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(myKycDocumentsProvider),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    children: [
                      _KycIntro(documents: items),
                      const SizedBox(height: 16),
                      if (items.isEmpty)
                        _EmptyDocuments(
                          onUpload: _busy ? null : _startUpload,
                        )
                      else
                        for (final doc in items)
                          _DocumentCard(
                            document: doc,
                            onResubmit: _busy ? null : _startUpload,
                          ),
                    ],
                  ),
                ),
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(myKycDocumentsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KycIntro extends StatelessWidget {
  const _KycIntro({required this.documents});

  final List<KycDocument> documents;

  @override
  Widget build(BuildContext context) {
    final approvedIdentity = documents.any(
      (doc) => doc.isApproved && kycIdentityTypes.contains(doc.docType),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  approvedIdentity ? Icons.verified : Icons.verified_user_outlined,
                  color: approvedIdentity ? AppColors.navy : AppColors.gold,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.kycTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(context.l10n.kycSubtitle),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: approvedIdentity ? 1 : 0,
              borderRadius: BorderRadius.circular(4),
              minHeight: 8,
            ),
            const SizedBox(height: 8),
            Text(
              approvedIdentity
                  ? context.l10n.kycIdentityApproved
                  : context.l10n.kycIdentityRequired,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDocuments extends StatelessWidget {
  const _EmptyDocuments({this.onUpload});

  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.folder_open_outlined, size: 48),
            const SizedBox(height: 12),
            Text(
              context.l10n.kycNoDocuments,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onUpload,
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(context.l10n.kycAddDocument),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({required this.document, this.onResubmit});

  final KycDocument document;
  final VoidCallback? onResubmit;

  @override
  Widget build(BuildContext context) {
    final color = switch (document.status) {
      'approved' => AppColors.navy,
      'rejected' => AppColors.alert,
      _ => AppColors.darkGold,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(Icons.description_outlined, color: color),
        title: Text(kycDocumentLabel(context, document.docType)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(kycStatusLabel(context, document.status)),
            if (document.rejectionReason != null) ...[
              const SizedBox(height: 4),
              Text(
                document.rejectionReason!,
                style: const TextStyle(color: AppColors.alert),
              ),
            ],
            if (document.createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                AddisTime.format(document.createdAt!),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
        trailing: document.isRejected
            ? TextButton(
                onPressed: onResubmit,
                child: Text(context.l10n.kycResubmit),
              )
            : null,
      ),
    );
  }
}

String kycDocumentLabel(BuildContext context, String type) {
  return switch (type) {
    'national_id' => context.l10n.kycNationalId,
    'kebele_id' => context.l10n.kycKebeleId,
    'passport' => context.l10n.kycPassport,
    'driving_license' => context.l10n.kycDrivingLicense,
    'selfie' => context.l10n.kycSelfie,
    'proof_of_address' => context.l10n.kycProofOfAddress,
    _ => context.l10n.kycOther,
  };
}

String kycStatusLabel(BuildContext context, String status) {
  return switch (status) {
    'approved' => context.l10n.kycApproved,
    'rejected' => context.l10n.kycRejected,
    'superseded' => context.l10n.kycSuperseded,
    _ => context.l10n.kycPending,
  };
}
