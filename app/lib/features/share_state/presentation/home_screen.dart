import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/connectivity_provider.dart';
import '../../../core/utils/money.dart';
import 'share_state_controller.dart';
import 'widgets/share_value_hero_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final share = ref.watch(shareStateControllerProvider);
    final offline = ref.watch(isOfflineProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Maida SACCO')),
      body: SafeArea(
        child: share.when(
          data: (data) => RefreshIndicator(
            onRefresh: () => ref.read(shareStateControllerProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (offline)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('You are offline. Write actions are disabled.'),
                  ),
                ShareValueHeroCard(
                  state: data.state,
                  isStale: data.isStale,
                  isOffline: offline,
                  onRefresh: () => ref.read(shareStateControllerProvider.notifier).refresh(),
                ),
                const SizedBox(height: 16),
                _MetricCard(label: 'Sold shares', value: '${data.state.soldShares}'),
                const SizedBox(height: 12),
                _MetricCard(label: 'Remaining shares', value: '${data.state.remainingShares}'),
                const SizedBox(height: 12),
                _MetricCard(label: 'Pooled cash', value: Money.formatEtb(data.state.pooledCash)),
                const SizedBox(height: 12),
                _MetricCard(label: 'Offer price', value: Money.formatEtb(data.state.offerPrice)),
              ],
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load share value.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(shareStateControllerProvider),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(child: Text(label, style: Theme.of(context).textTheme.titleMedium)),
            Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
