import 'share_state.dart';
import 'share_pricing.dart';

abstract class ShareStateRepository {
  Future<ShareState> getShareState();
  Future<List<ShareState>> getShareHistory({
    required int limit,
    int? beforeVersion,
  });
  Stream<ShareState> watchShareState();
  Future<SharePricing> getSharePricing();
}
