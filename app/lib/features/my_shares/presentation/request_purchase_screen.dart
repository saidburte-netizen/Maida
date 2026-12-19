import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/live_price_badge.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/price_change_indicator.dart';
import 'my_shares_providers.dart';

class RequestPurchaseScreen extends ConsumerStatefulWidget {
  const RequestPurchaseScreen({super.key});

  @override
  ConsumerState<RequestPurchaseScreen> createState() =>
      _RequestPurchaseScreenState();
}

class _RequestPurchaseScreenState extends ConsumerState<RequestPurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shares = TextEditingController(text: '1');
  int _count = 1;

  @override
  void dispose() {
    _shares.dispose();
    super.dispose();
  }

  void _setCount(int value) {
    final next = value < 0 ? 0 : value;
    setState(() => _count = next);
    _shares.text = '$next';
  }

  Future<void> _submit(int remaining) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_count <= 0 || _count > remaining) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.insufficientSharesError)),
      );
      return;
    }
    final ok = await ref
        .read(purchaseRequestControllerProvider.notifier)
        .submit(_count);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.requestSubmitted)));
      context.go('/my-shares');
    }
  }

  @override
  Widget build(BuildContext context) {
    final share = ref.watch(shareStateControllerProvider);
    final pricing = ref.watch(sharePricingProvider).valueOrNull;
    final change = ref.watch(priceChangeProvider).valueOrNull;
    final request = ref.watch(purchaseRequestControllerProvider);
    final offline = ref.watch(isOfflineProvider);
    final busy = request.isLoading;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.requestBuyShares)),
      body: BrandedPageBackground(
        child: SafeArea(
          child: share.when(
            data: (data) {
              final remaining = pricing?.availableShares ?? 0;
              final price = pricing?.computedPrice ?? '0.00';
              final total = Money.formatDecimalEtb(
                Money.multiply(Money.parse(price), _count),
              );
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text('Live price per share'),
                                  ),
                                  LivePriceBadge(
                                    live: pricing?.liveMode ?? false,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                Money.formatEtb(price),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'This is the live price. The final amount is '
                                'set when an admin confirms your request.',
                                style: TextStyle(fontSize: 12),
                              ),
                              if (change != null) ...[
                                const SizedBox(height: 4),
                                PriceChangeIndicator(change: change),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(context.l10n.remainingShares),
                                  ),
                                  Text('$remaining'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        context.l10n.sharesToBuy,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          IconButton.filledTonal(
                            onPressed: busy || _count <= 0
                                ? null
                                : () => _setCount(_count - 1),
                            icon: const Icon(Icons.remove),
                            tooltip: context.l10n.back,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _shares,
                              keyboardType: TextInputType.number,
                              enabled: !busy,
                              textAlign: TextAlign.center,
                              decoration: InputDecoration(
                                labelText: context.l10n.sharesToBuy,
                                helperText: context.l10n.remainingAvailable(
                                  remaining,
                                ),
                              ),
                              onChanged: (value) {
                                final parsed = int.tryParse(value) ?? 0;
                                setState(() => _count = parsed);
                              },
                              validator: (value) {
                                final parsed = int.tryParse(value ?? '') ?? 0;
                                if (parsed <= 0)
                                  return context.l10n.positiveNumber;
                                if (parsed > remaining)
                                  return context.l10n.insufficientSharesError;
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: busy || _count >= remaining
                                ? null
                                : () => _setCount(_count + 1),
                            icon: const Icon(Icons.add),
                            tooltip: context.l10n.next,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Card(
                        color: AppColors.tint,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Amount at live price',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ),
                              Text(
                                total,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(color: AppColors.navy),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (offline) ...[
                        const SizedBox(height: 12),
                        Text(
                          context.l10n.cannotWriteOffline,
                          style: const TextStyle(color: AppColors.darkGold),
                        ),
                      ],
                      if (request.hasError) ...[
                        const SizedBox(height: 12),
                        Text(
                          failureMessage(
                            context,
                            FailureMapper.from(request.error as Object),
                          ),
                          style: const TextStyle(color: AppColors.alert),
                        ),
                      ],
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: busy || offline
                            ? null
                            : () => _submit(remaining),
                        child: busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(context.l10n.submitRequest),
                      ),
                    ],
                  ),
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(child: Text(context.l10n.loadFailed)),
          ),
        ),
      ),
    );
  }
}
