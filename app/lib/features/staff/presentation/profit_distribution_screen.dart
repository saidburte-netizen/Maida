import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

final profitDistributionsProvider =
    FutureProvider.autoDispose<List<ProfitDistribution>>((ref) async {
      return ref.watch(staffRepositoryProvider).listProfitDistributions();
    });

class ProfitDistributionScreen extends ConsumerStatefulWidget {
  const ProfitDistributionScreen({super.key});
  @override
  ConsumerState<ProfitDistributionScreen> createState() =>
      _ProfitDistributionScreenState();
}

class _ProfitDistributionScreenState
    extends ConsumerState<ProfitDistributionScreen> {
  final _label = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _distribute() async {
    final label = _label.text.trim();
    final amount = _amount.text.trim();
    if (label.isEmpty || amount.isEmpty) {
      _msg('Enter label and profit amount.');
      return;
    }
    final parsed = double.tryParse(amount);
    if (parsed == null || parsed <= 0) {
      _msg('Profit amount must be a positive number.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Distribute profit'),
        content: Text(
          'Distribute ETB ${Money.formatEtb(parsed.toStringAsFixed(2))} for "$label"? This will save per-member profit records.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Distribute'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(staffRepositoryProvider)
          .createProfitDistribution(
            label: label,
            totalProfit: parsed.toStringAsFixed(2),
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
      _label.clear();
      _amount.clear();
      _note.clear();
      ref.invalidate(profitDistributionsProvider);
      if (mounted) _msg('Profit distributed and saved to member records.');
    } catch (e) {
      if (mounted) _errMsg(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openReport(ProfitDistribution d) async {
    showDialog<void>(
      context: context,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final report = await ref
          .read(staffRepositoryProvider)
          .getProfitDistribution(d.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (ctx) => _ReportSheet(report: report),
      );
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        _errMsg(e);
      }
    }
  }

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  void _errMsg(Object e) =>
      _msg(failureMessage(context, FailureMapper.from(e)));

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(profitDistributionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profit Distribution')),
      body: BrandedPageBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Distribute annual profit',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Enter total profit (ETB). System distributes by each member\'s saved shares and records it.',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _label,
                      decoration: const InputDecoration(
                        labelText: 'Label (e.g. 2026 Annual Profit)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _amount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Total profit (ETB)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _note,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _busy ? null : _distribute,
                      icon: const Icon(Icons.calculate_outlined),
                      label: Text(
                        _busy ? 'Distributing...' : 'Distribute & Save',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Distribution records',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            list.when(
              data: (items) => items.isEmpty
                  ? const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No distributions yet.'),
                      ),
                    )
                  : Column(
                      children: items
                          .map(
                            (d) => Card(
                              child: ListTile(
                                title: Text(
                                  d.label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  'Profit: ETB ${Money.formatEtb(d.totalProfit)} • Members: ${d.memberCount} • Shares: ${d.totalShares}',
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _openReport(d),
                              ),
                            ),
                          )
                          .toList(),
                    ),
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(failureMessage(context, FailureMapper.from(e))),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportSheet extends StatelessWidget {
  const _ReportSheet({required this.report});
  final ProfitDistributionReport report;

  String _csv() {
    final b = StringBuffer();
    b.writeln('Member Name,Phone,Shares,Share %,Profit (ETB)');
    for (final l in report.lines) {
      final name = l.fullName.replaceAll(',', ' ');
      b.writeln(
        '$name,${l.phone},${l.shares},${l.sharePercent},${l.profitAmount}',
      );
    }
    b.writeln(
      'TOTAL,,${report.distribution.totalShares},100,${report.distribution.distributedAmount}',
    );
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final d = report.distribution;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder: (ctx, controller) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              d.label,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Total profit: ETB ${Money.formatEtb(d.totalProfit)} • Shares: ${d.totalShares} • Members: ${d.memberCount}',
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: _csv()));
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'CSV report copied. Paste into Excel/Sheets and send to bank.',
                          ),
                        ),
                      );
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Copy CSV report'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                controller: controller,
                itemCount: report.lines.length,
                itemBuilder: (_, i) {
                  final l = report.lines[i];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.fullName.isEmpty ? l.memberId : l.fullName),
                    subtitle: Text(
                      '${l.phone} • ${l.shares} shares • ${l.sharePercent}%',
                    ),
                    trailing: Text(
                      'ETB ${Money.formatEtb(l.profitAmount)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
