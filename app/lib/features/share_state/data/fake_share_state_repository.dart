import 'dart:async';

import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/domain/share_report.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/share_state/domain/share_state_repository.dart';

class FakeShareStateRepository implements ShareStateRepository {
  FakeShareStateRepository({
    required this.state,
    List<ShareState>? history,
    List<SharePricePoint>? priceHistory,
    this.report,
    this.liveMode = false,
    this.priceUpdateHours = 24,
  }) : history = history ?? <ShareState>[],
       priceHistory = priceHistory ?? <SharePricePoint>[];

  ShareState state;
  List<ShareState> history;
  List<SharePricePoint> priceHistory;
  ShareReport? report;
  final List<int> reportDays = <int>[];
  bool liveMode;
  int priceUpdateHours;
  Object? error;
  final StreamController<ShareState> _controller =
      StreamController<ShareState>.broadcast();

  @override
  Future<ShareState> getShareState() async {
    if (error != null) {
      final e = error!;
      if (e is Exception || e is Error) throw e;
      throw Exception(e);
    }
    return state;
  }

  @override
  Future<List<ShareState>> getShareHistory({
    required int limit,
    int? beforeVersion,
  }) async {
    if (error != null) {
      final e = error!;
      if (e is Exception || e is Error) throw e;
      throw Exception(e);
    }
    return history.take(limit).toList();
  }

  @override
  Stream<ShareState> watchShareState() => _controller.stream;

  @override
  Future<SharePricing> getSharePricing() async {
    if (error != null) {
      final e = error!;
      if (e is Exception || e is Error) throw e;
      throw Exception(e);
    }
    final available = state.authorizedShares - state.soldShares;
    final basis = state.soldShares == 0 ? 'offer' : 'computed';
    return SharePricing(
      pooledCash: state.pooledCash,
      netOtherAssets: '0.00',
      soldShares: state.soldShares,
      authorizedShares: state.authorizedShares,
      availableShares: available,
      offerPrice: state.offerPrice,
      computedPrice: state.currentShareValue,
      priceBasis: basis,
      asOf: state.asOf,
      priceUpdateHours: priceUpdateHours,
      liveMode: liveMode,
      nextUpdateAt: liveMode
          ? null
          : DateTime.now().toUtc().add(Duration(hours: priceUpdateHours)),
    );
  }

  @override
  Future<List<SharePricePoint>> listSharePriceHistory({
    required int limit,
  }) async {
    if (error != null) {
      final e = error!;
      if (e is Exception || e is Error) throw e;
      throw Exception(e);
    }
    return priceHistory.take(limit).toList();
  }

  @override
  Future<ShareReport> getShareReport({int days = 30}) async {
    reportDays.add(days);
    if (error != null) {
      final e = error!;
      if (e is Exception || e is Error) throw e;
      throw Exception(e);
    }
    final current = report;
    if (current != null) return current;
    final available = state.authorizedShares - state.soldShares;
    return ShareReport(
      summary: ShareReportSummary(
        price: state.currentShareValue,
        soldShares: state.soldShares,
        remainingShares: available,
        pooledCash: state.pooledCash,
        netOtherAssets: '0.00',
        holders: state.soldShares > 0 ? 1 : 0,
        totalIssued: state.soldShares,
        totalRedeemed: 0,
      ),
      series: const <ShareReportPoint>[],
    );
  }

  void emit(ShareState next) {
    state = next;
    _controller.add(next);
  }

  Future<void> dispose() => _controller.close();
}
