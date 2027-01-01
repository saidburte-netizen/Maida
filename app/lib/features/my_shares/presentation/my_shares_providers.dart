import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/features/my_shares/data/supabase_my_shares_repository.dart';
import 'package:maida_sacco/features/my_shares/domain/my_shares_models.dart';
import 'package:maida_sacco/features/my_shares/domain/my_shares_repository.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';

final mySharesRepositoryProvider = Provider<MySharesRepository>((ref) {
  return SupabaseMySharesRepository(ref.watch(supabaseClientProvider));
});

final holdingsProvider = FutureProvider.autoDispose<MemberHolding>((ref) {
  ref.watch(sharePriceEventsProvider);
  return ref.watch(mySharesRepositoryProvider).getHoldings();
});

final myRequestsProvider =
    FutureProvider.autoDispose<List<SharePurchaseRequest>>((ref) {
      ref.watch(sharePriceEventsProvider);
      return ref.watch(mySharesRepositoryProvider).listRequests();
    });

final myTransactionsProvider = FutureProvider.autoDispose
    .family<List<MemberTransaction>, int>((ref, limit) {
      ref.watch(sharePriceEventsProvider);
      return ref
          .watch(mySharesRepositoryProvider)
          .listTransactions(limit: limit);
    });

final purchaseRequestControllerProvider =
    AsyncNotifierProvider<PurchaseRequestController, void>(
      PurchaseRequestController.new,
      isAutoDispose: true,
    );

class PurchaseRequestController extends AsyncNotifier<void> {
  String _idempotencyKey = Idempotency.next();

  @override
  Future<void> build() async {}

  Future<bool> submit(int shares) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(mySharesRepositoryProvider)
          .requestPurchase(shares: shares, idempotencyKey: _idempotencyKey);
      ref.invalidate(myRequestsProvider);
      ref.invalidate(holdingsProvider);
      state = const AsyncData(null);
      _idempotencyKey = Idempotency.next();
      return true;
    } catch (error, stack) {
      state = AsyncError(error, stack);
      return false;
    }
  }

  String get idempotencyKey => _idempotencyKey;
}
