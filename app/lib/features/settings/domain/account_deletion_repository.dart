import 'account_deletion_request.dart';

abstract class AccountDeletionRepository {
  Future<AccountDeletionRequest> requestDeletion();
  Future<List<AccountDeletionRequest>> listMyRequests();
  Future<List<AccountDeletionRequest>> listStaffRequests();
  Future<void> reviewRequest({
    required String requestId,
    required String decision,
  });
}
