import 'my_shares_models.dart';

abstract class MySharesRepository {
  Future<MemberHolding> getHoldings();
  Future<SharePurchaseRequest> requestPurchase({
    required int shares,
    required String idempotencyKey,
  });
  Future<List<SharePurchaseRequest>> listRequests();
  Future<List<MemberTransaction>> listTransactions({
    required int limit,
    String? beforeId,
  });
}
