import 'package:maida_sacco/features/my_shares/domain/my_shares_models.dart';
import 'package:maida_sacco/features/my_shares/domain/my_shares_repository.dart';

class FakeMySharesRepository implements MySharesRepository {
  int holdings = 10;
  List<SharePurchaseRequest> requests = <SharePurchaseRequest>[];
  List<MemberTransaction> transactions = <MemberTransaction>[];
  Object? requestError;
  int requestCalls = 0;
  final List<String> idempotencyKeys = <String>[];

  @override
  Future<MemberHolding> getHoldings() async => MemberHolding(shares: holdings);

  @override
  Future<List<SharePurchaseRequest>> listRequests() async => requests;

  @override
  Future<List<MemberTransaction>> listTransactions({
    required int limit,
    String? beforeId,
  }) async {
    return transactions.take(limit).toList();
  }

  @override
  Future<SharePurchaseRequest> requestPurchase({
    required int shares,
    required String idempotencyKey,
  }) async {
    requestCalls++;
    idempotencyKeys.add(idempotencyKey);
    if (requestError != null) throw requestError!;
    final request = SharePurchaseRequest(
      id: 'req-$requestCalls',
      shares: shares,
      status: PurchaseRequestStatus.pending,
      createdAt: DateTime.utc(2026, 1, 1),
    );
    requests = [request, ...requests];
    return request;
  }
}
