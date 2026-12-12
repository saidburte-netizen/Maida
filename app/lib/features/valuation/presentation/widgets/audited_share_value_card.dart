import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/valuation/domain/valuation_models.dart';
import 'package:maida_sacco/features/valuation/presentation/valuation_providers.dart';

class AuditedShareValueCard extends ConsumerWidget {
  const AuditedShareValueCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metrics = ref.watch(valuationMetricsProvider);
    final offline = ref.watch(isOfflineProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: metrics.when(
          data: (data) => _content(context, ref, data, offline),
          loading: () => const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => _error(context, ref, offline),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    ValuationMetrics? data,
    bool offline,
  ) {
    if (data == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(context, offline),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.hourglass_empty, color: AppColors.slate),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.valuationNotPublished,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.valuationNotPublishedBody,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context, offline),
        const SizedBox(height: 6),
        Text(
          context.l10n.auditedAsOf(AddisTime.format(data.asOf)),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.slate),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _valueTile(
                context,
                label: context.l10n.auditedVps,
                value: data.vps == null ? '—' : Money.formatEtb(data.vps!),
                emphasis: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _valueTile(
                context,
                label: context.l10n.auditedEps,
                value: data.eps == null ? '—' : Money.formatEtb(data.eps!),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _valueTile(
                context,
                label: context.l10n.auditedNetAssets,
                value: Money.formatEtb(data.netAssets),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _valueTile(
                context,
                label: context.l10n.fiscalYear,
                value: '${data.fiscalYear}',
                footnote:
                    '${context.l10n.fiscalYearEnd}: ${data.fiscalYearEndDate}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${context.l10n.shareBasis}: ${_basisLabel(context, data.shareBasis)}',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.slate),
        ),
      ],
    );
  }

  Widget _header(BuildContext context, bool offline) {
    return Row(
      children: [
        const Icon(Icons.verified_outlined, color: AppColors.navy),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            context.l10n.auditedShareValue,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (offline)
          Tooltip(
            message: context.l10n.valuationOffline,
            child: const Icon(Icons.cloud_off, color: AppColors.darkGold),
          ),
      ],
    );
  }

  Widget _error(BuildContext context, WidgetRef ref, bool offline) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context, offline),
        const SizedBox(height: 14),
        Row(
          children: [
            const Icon(
              Icons.insights_outlined,
              color: AppColors.slate,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                offline
                    ? context.l10n.valuationOffline
                    : context.l10n.valuationNotPublishedBody,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.slate),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => ref.invalidate(valuationMetricsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(context.l10n.retry),
          ),
        ),
      ],
    );
  }

  Widget _valueTile(
    BuildContext context, {
    required String label,
    required String value,
    String? footnote,
    bool emphasis = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: emphasis ? AppColors.navy : AppColors.ink,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (footnote != null) ...[
            const SizedBox(height: 2),
            Text(
              footnote,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  String _basisLabel(BuildContext context, String basis) {
    return basis == 'sold'
        ? context.l10n.shareBasisSold
        : context.l10n.shareBasisAuthorized;
  }
}
