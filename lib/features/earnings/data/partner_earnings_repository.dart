import '../../../core/network/api_client.dart';
import '../../delivery/data/models/delivery_models.dart';

class PartnerEarningsRepository {
  PartnerEarningsRepository({ApiClient? apiClient})
      : _api = apiClient ?? ApiClient.instance;

  final ApiClient _api;

  Future<EarningsSummary> getEarnings(String period) async {
    final res = await _api.get(
      '/partner/earnings',
      query: {'period': period},
    );
    return EarningsSummary.fromJson(res.data as Map<String, dynamic>);
  }

  Future<({PayoutRecord payout, String message})> requestWithdrawal({
    required int amount,
    required String upiId,
  }) async {
    final res = await _api.post(
      '/partner/payouts/withdraw',
      body: {
        'amount': amount,
        'upiId': upiId,
      },
    );
    return (
      payout: PayoutRecord.fromJson(res.data as Map<String, dynamic>),
      message: res.message,
    );
  }
}
