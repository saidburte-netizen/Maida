import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_providers.dart';
import 'package:maida_sacco/features/notifications/presentation/notification_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';
import 'package:maida_sacco/features/share_trade/data/supabase_share_trade_repository.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_repository.dart';

final shareTradeRepositoryProvider = Provider<ShareTradeRepository>((ref) {
  return SupabaseShareTradeRepository(ref.watch(supabaseClientProvider));
});

typedef CandleQuery = ({String interval, DateTime? from, DateTime? to});

final shareMarketSummaryProvider =
    FutureProvider.autoDispose<ShareMarketSummary>((ref) {
      ref.watch(sharePriceEventsProvider);
      return ref.watch(shareTradeRepositoryProvider).getMarketSummary();
    });

final shareAboutProvider = FutureProvider.autoDispose<ShareAbout>((ref) {
  ref.watch(sharePriceEventsProvider);
  return ref.watch(shareTradeRepositoryProvider).getAbout();
});

final shareHoldingSummaryProvider =
    FutureProvider.autoDispose<ShareHoldingSummary>((ref) {
      ref.watch(sharePriceEventsProvider);
      return ref.watch(shareTradeRepositoryProvider).getHoldingSummary();
    });

final shareCandlesProvider = FutureProvider.autoDispose
    .family<ShareCandles, CandleQuery>((ref, query) {
      ref.watch(sharePriceEventsProvider);
      return ref
          .watch(shareTradeRepositoryProvider)
          .getCandles(interval: query.interval, from: query.from, to: query.to);
    });

/// Compact 7-day preview: 4-hour candles over the server's 30-day window,
/// sliced to the last 42 candles (7 days).
final sharePreviewCandlesProvider = FutureProvider.autoDispose<ShareCandles>((
  ref,
) async {
  final all = await ref.watch(
    shareCandlesProvider((interval: '4h', from: null, to: null)).future,
  );
  final candles = all.candles.length > 42
      ? all.candles.sublist(all.candles.length - 42)
      : all.candles;
  return ShareCandles(
    interval: all.interval,
    from: all.from,
    to: all.to,
    snapshotCount: all.snapshotCount,
    candles: candles,
  );
});

final myTradeRequestsProvider = FutureProvider.autoDispose<TradeRequestList>((
  ref,
) {
  ref.watch(sharePriceEventsProvider);
  return ref.watch(shareTradeRepositoryProvider).listMyRequests();
});

final tradeRequestDetailProvider = FutureProvider.autoDispose
    .family<TradeRequest, String>((ref, requestId) {
      ref.watch(sharePriceEventsProvider);
      return ref
          .watch(shareTradeRepositoryProvider)
          .getRequestDetail(requestId);
    });

final tradeMessagesProvider = FutureProvider.autoDispose
    .family<TradeMessageList, String>((ref, requestId) {
      return ref.watch(shareTradeRepositoryProvider).listMessages(requestId);
    });

final staffTradeInboxProvider = FutureProvider.autoDispose
    .family<TradeInbox, String>((ref, filter) {
      ref.watch(sharePriceEventsProvider);
      return ref.watch(shareTradeRepositoryProvider).listInbox(filter: filter);
    });

final tradeReviewersProvider = FutureProvider.autoDispose<List<TradeReviewer>>((
  ref,
) {
  return ref.watch(shareTradeRepositoryProvider).listReviewers();
});

final staffTradeUnreadCountProvider = FutureProvider.autoDispose<int>((
  ref,
) async {
  final inbox = await ref.watch(staffTradeInboxProvider('open').future);
  return inbox.unreadTotal;
});

/// Invalidates every member-facing market/trade provider after a mutation.
void refreshShareTradeData(WidgetRef ref, {String? requestId}) {
  ref
    ..invalidate(shareMarketSummaryProvider)
    ..invalidate(shareAboutProvider)
    ..invalidate(shareHoldingSummaryProvider)
    ..invalidate(shareCandlesProvider)
    ..invalidate(sharePreviewCandlesProvider)
    ..invalidate(myTradeRequestsProvider)
    ..invalidate(holdingsProvider)
    ..invalidate(shareStateControllerProvider)
    ..invalidate(sharePricingProvider)
    ..invalidate(sharePriceHistoryProvider)
    ..invalidate(priceChangeProvider)
    ..invalidate(shareReportProvider)
    ..invalidate(notificationsProvider)
    ..invalidate(unreadNotificationCountProvider);
  if (requestId != null) {
    ref
      ..invalidate(tradeRequestDetailProvider(requestId))
      ..invalidate(tradeMessagesProvider(requestId));
  }
}

/// Invalidates every staff-facing trade provider after a review mutation.
void refreshTradeStaffData(WidgetRef ref, {String? requestId}) {
  ref
    ..invalidate(staffTradeInboxProvider)
    ..invalidate(staffTradeUnreadCountProvider)
    ..invalidate(tradeReviewersProvider)
    ..invalidate(balanceCheckProvider)
    ..invalidate(notificationsProvider)
    ..invalidate(unreadNotificationCountProvider)
    ..invalidate(holdingsProvider)
    ..invalidate(shareStateControllerProvider)
    ..invalidate(sharePricingProvider)
    ..invalidate(sharePriceHistoryProvider)
    ..invalidate(priceChangeProvider)
    ..invalidate(shareReportProvider)
    ..invalidate(shareMarketSummaryProvider)
    ..invalidate(shareAboutProvider)
    ..invalidate(shareCandlesProvider)
    ..invalidate(sharePreviewCandlesProvider)
    ..invalidate(myTradeRequestsProvider);
  if (requestId != null) {
    ref
      ..invalidate(tradeRequestDetailProvider(requestId))
      ..invalidate(tradeMessagesProvider(requestId));
  }
}
