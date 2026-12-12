import 'dart:async';

import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/share_state/domain/share_state_repository.dart';

class FakeShareStateRepository implements ShareStateRepository {
  FakeShareStateRepository({required this.state, List<ShareState>? history})
    : history = history ?? <ShareState>[];

  ShareState state;
  List<ShareState> history;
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
    );
  }

  void emit(ShareState next) {
    state = next;
    _controller.add(next);
  }

  Future<void> dispose() => _controller.close();
}
