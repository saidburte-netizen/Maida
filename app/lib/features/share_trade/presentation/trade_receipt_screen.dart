import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/core/widgets/shimmer_box.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/trade_widgets.dart';

class TradeReceiptScreen extends ConsumerStatefulWidget {
  const TradeReceiptScreen({required this.requestId, super.key});

  final String requestId;

  @override
  ConsumerState<TradeReceiptScreen> createState() => _TradeReceiptScreenState();
}

class _TradeReceiptScreenState extends ConsumerState<TradeReceiptScreen> {
  bool _saving = false;

  Future<void> _download(List<({String label, String value})> rows) async {
    if (_saving) return;
    setState(() => _saving = true);
    final l10n = context.l10n;
    final title = l10n.tradeReceiptTitle;
    final receiptNumber = _value(rows, l10n.tradeReceiptNumber);
    final thankYou = l10n.tradeReceiptThankYou;
    try {
      final bytes = await _renderReceipt(
        title: title,
        subtitle: receiptNumber,
        rows: rows,
        thankYou: thankYou,
      );
      final safeName = receiptNumber.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');
      final result = await FilePicker.saveFile(
        fileName: 'receipt-$safeName.png',
        bytes: bytes,
        mimeType: 'image/png',
      );
      if (!mounted) return;
      if (result != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.tradeReceiptSaved)));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.tradeReceiptDownloadFailed)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _value(
    List<({String label, String value})> rows,
    String label,
  ) {
    for (final row in rows) {
      if (row.label == label) return row.value;
    }
    return '';
  }

  static Future<Uint8List> _renderReceipt({
    required String title,
    required String subtitle,
    required List<({String label, String value})> rows,
    required String thankYou,
  }) async {
    const width = 760.0;
    const padding = 36.0;
    const rowHeight = 46.0;
    final height = 190 + rows.length * rowHeight + 90;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, ui.Rect.fromLTWH(0, 0, width, height));
    final bounds = ui.Rect.fromLTWH(0, 0, width, height);
    canvas.drawRect(bounds, Paint()..color = Colors.white);

    const headerHeight = 128.0;
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, width, headerHeight),
      Paint()..color = AppColors.navyDeep,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(0, headerHeight - 5, width, 5),
      Paint()..color = AppColors.gold,
    );
    _paintText(
      canvas,
      title,
      const Offset(padding, 38),
      color: Colors.white,
      fontSize: 26,
      weight: FontWeight.w800,
      maxWidth: width - padding * 2,
    );
    _paintText(
      canvas,
      subtitle,
      const Offset(padding, 78),
      color: AppColors.gold,
      fontSize: 15,
      weight: FontWeight.w700,
      maxWidth: width - padding * 2,
    );

    var y = headerHeight + 28;
    for (final row in rows) {
      _paintText(
        canvas,
        row.label,
        Offset(padding, y),
        color: AppColors.slate,
        fontSize: 13,
      );
      _paintText(
        canvas,
        row.value,
        Offset(padding + 230, y),
        color: AppColors.ink,
        fontSize: 14,
        weight: FontWeight.w700,
        maxWidth: width - padding * 2 - 230,
      );
      y += rowHeight;
      canvas.drawLine(
        Offset(padding, y - 12),
        Offset(width - padding, y - 12),
        Paint()..color = const Color(0xFFE3E8F2),
      );
    }
    _paintText(
      canvas,
      thankYou,
      Offset(padding, y + 12),
      color: AppColors.navy,
      fontSize: 13,
      weight: FontWeight.w700,
      maxWidth: width - padding * 2,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('receipt image unavailable');
    return data.buffer.asUint8List();
  }

  static void _paintText(
    Canvas canvas,
    String text,
    Offset offset, {
    required Color color,
    required double fontSize,
    FontWeight weight = FontWeight.w400,
    double maxWidth = 600,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
          fontFamily: 'Carlito',
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    painter.paint(canvas, offset);
  }

  @override
  Widget build(BuildContext context) {
    final requestAsync = ref.watch(
      tradeRequestDetailProvider(widget.requestId),
    );
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Text(context.l10n.tradeReceipt),
      ),
      body: BrandedPageBackground(
        child: SafeArea(
          child: requestAsync.when(
            data: (request) {
              final l10n = context.l10n;
              final rows = _rows(context, request);
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(
                  tradeRequestDetailProvider(widget.requestId),
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    _ReceiptCard(request: request, rows: rows),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      key: const Key('receipt-download'),
                      onPressed: _saving ? null : () => _download(rows),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.download_outlined),
                      label: Text(l10n.tradeDownloadReceipt),
                    ),
                    if (request.status != TradeStatus.completed) ...[
                      const SizedBox(height: 12),
                      Card(
                        color: AppColors.tint,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            l10n.tradeStatusCompletedBanner,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  ShimmerBox(height: 420),
                  SizedBox(height: 16),
                  ShimmerBox(height: 48),
                ],
              ),
            ),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () =>
                  ref.invalidate(tradeRequestDetailProvider(widget.requestId)),
            ),
          ),
        ),
      ),
    );
  }

  List<({String label, String value})> _rows(
    BuildContext context,
    TradeRequest request,
  ) {
    final l10n = context.l10n;
    final completed = request.completedAt ?? request.approvedAt;
    return [
      (label: l10n.tradeReceiptNumber, value: request.receiptNumber ?? '—'),
      (
        label: l10n.tradeReceiptMember,
        value: [
          if ((request.memberName ?? '').isNotEmpty) request.memberName!,
          if ((request.memberNo ?? '').isNotEmpty) request.memberNo!,
        ].join(' · '),
      ),
      (label: l10n.tradeType, value: tradeTypeLabel(context, request.type)),
      (label: l10n.tradeShares, value: '${request.sharesRequested}'),
      (
        label: l10n.tradeFinalPrice,
        value: Money.formatEtb(request.finalPrice ?? '0.00'),
      ),
      (
        label: l10n.tradeFinalAmount,
        value: Money.formatEtb(request.finalAmount ?? '0.00'),
      ),
      (
        label: l10n.tradePaymentReference,
        value: request.paymentReference ?? '—',
      ),
      (
        label: l10n.tradeReceiptCompletedAt,
        value: completed == null ? '—' : AddisTime.format(completed),
      ),
      (
        label: l10n.tradeReceiptServedBy,
        value: request.assignedName ?? request.approvedBy ?? 'SACCO staff',
      ),
      (
        label: l10n.tradeReceiptShareLedger,
        value: request.shareLedgerId ?? '—',
      ),
      (label: l10n.tradeReceiptCashLedger, value: request.cashLedgerId ?? '—'),
    ];
  }
}

class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({required this.request, required this.rows});

  final TradeRequest request;
  final List<({String label, String value})> rows;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      key: const Key('trade-receipt-card'),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.navyDeep,
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.receipt_long,
                      color: AppColors.gold,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tradeReceiptTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TradeTypeBadge(type: request.type, dark: true),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  request.receiptNumber ?? '—',
                  key: const Key('receipt-number'),
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          Container(height: 4, color: AppColors.gold),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
            child: Column(
              children: [
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 120,
                          child: Text(
                            row.label,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            row.value,
                            textAlign: TextAlign.right,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(),
                const SizedBox(height: 4),
                Text(
                  l10n.tradeReceiptThankYou,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
