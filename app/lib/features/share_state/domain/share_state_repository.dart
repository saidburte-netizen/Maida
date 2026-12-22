import 'share_price_history.dart';
import 'share_pricing.dart';
import 'share_report.dart';
import 'share_state.dart';

abstract class ShareStateRepository {
  Future<ShareState> getShareState();
  Future<List<ShareState>> getShareHistory({
    required int limit,
    int? beforeVersion,
  });
  Stream<ShareState> watchShareState();
  Future<SharePricing> getSharePricing();
  Future<List<SharePricePoint>> listSharePriceHistory({required int limit});
  Future<ShareReport> getShareReport({int days = 30});
}
