import 'pool_models.dart';

abstract class PoolRepository {
  Future<PoolOverview> overview();

  Future<List<PoolPolicy>> policies();

  Future<int> proposePolicy({
    required Map<String, double> allocations,
    required double minReservePct,
    String? note,
  });

  Future<void> decidePolicy({
    required int version,
    required String decision,
    String? note,
  });

  Future<void> allocate({
    required String poolCode,
    required String amount,
    required String memo,
    required String idempotencyKey,
  });

  Future<DisburseCheck> canDisburse({
    required String poolCode,
    required String amount,
  });

  Future<void> disburse({
    required String poolCode,
    required String amount,
    required String memo,
    required String idempotencyKey,
  });

  Future<void> transfer({
    required String fromCode,
    required String toCode,
    required String amount,
    required String memo,
    required String idempotencyKey,
  });

  Future<List<PoolBalanceProblem>> checkBalances();
}
