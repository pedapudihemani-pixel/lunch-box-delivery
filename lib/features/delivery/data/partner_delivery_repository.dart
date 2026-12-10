import '../../../core/network/api_client.dart';
import 'models/delivery_models.dart';

class CompleteDeliveryResult {
  const CompleteDeliveryResult({
    required this.orderId,
    required this.handedOverTo,
    required this.earnedAmount,
    required this.todayDeliveries,
    required this.todayEarnings,
  });

  final String orderId;
  final String handedOverTo;
  final int earnedAmount;
  final int todayDeliveries;
  final int todayEarnings;
}

class PartnerDeliveryRepository {
  PartnerDeliveryRepository({ApiClient? apiClient})
      : _api = apiClient ?? ApiClient.instance;

  final ApiClient _api;

  Future<PartnerDashboardData> getDashboard() async {
    final res = await _api.get('/partner/dashboard');
    final data = res.data as Map<String, dynamic>;
    return PartnerDashboardData.fromJson(data);
  }

  Future<({bool isOnDuty, String message})> setDutyStatus({
    required bool isOnDuty,
    double? lat,
    double? lng,
  }) async {
    final res = await _api.patch(
      '/partner/duty-status',
      body: {
        'isOnDuty': isOnDuty,
        'lat': ?lat,
        'lng': ?lng,
      },
    );
    final data = res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : const <String, dynamic>{};
    return (
      isOnDuty: data['isOnDuty'] == true,
      message: res.message,
    );
  }

  Future<void> pushLocation({
    String? orderId,
    required double lat,
    required double lng,
    int? etaMinutes,
    double? remainingKm,
  }) async {
    await _api.post(
      '/partner/location',
      body: {
        if (orderId != null && orderId.isNotEmpty) 'orderId': orderId,
        'lat': lat,
        'lng': lng,
        'etaMinutes': ?etaMinutes,
        if (remainingKm != null)
          'remainingKm': double.parse(remainingKm.toStringAsFixed(2)),
      },
    );
  }

  Future<({List<DeliveryOrder> newAssignments, List<DeliveryOrder> activeOrders})>
      getPresentOrders() async {
    final res = await _api.get('/partner/orders/present');
    final data = res.data as Map<String, dynamic>;
    final newAssignments =
        (data['newAssignments'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(DeliveryOrder.fromJson)
            .toList();
    final activeOrders = (data['activeOrders'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(DeliveryOrder.fromJson)
        .toList();
    return (newAssignments: newAssignments, activeOrders: activeOrders);
  }

  Future<DeliveryOrder> getOrder(String orderId) async {
    final res = await _api.get('/partner/orders/$orderId');
    return DeliveryOrder.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> acceptOrder(String orderId) async {
    await _api.post('/partner/orders/$orderId/accept', body: const {});
  }

  Future<int?> verifyPickup({
    required String orderId,
    required String otp,
    required int boxCount,
  }) async {
    final res = await _api.post(
      '/partner/orders/$orderId/verify-pickup',
      body: {
        'otp': otp,
        'boxCount': boxCount,
      },
    );
    final data = res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : const <String, dynamic>{};
    final pickups = data['todayPickups'];
    return pickups is num ? pickups.toInt() : null;
  }

  Future<CompleteDeliveryResult> completeDelivery({
    required String orderId,
    required String otp,
    required String handedOverTo,
    required double lat,
    required double lng,
  }) async {
    final res = await _api.post(
      '/partner/orders/$orderId/complete-delivery',
      body: {
        'otp': otp,
        'handedOverTo': handedOverTo,
        'lat': lat,
        'lng': lng,
      },
    );
    final data = res.data as Map<String, dynamic>;
    return CompleteDeliveryResult(
      orderId: data['orderId']?.toString() ?? orderId,
      handedOverTo: data['handedOverTo']?.toString() ?? handedOverTo,
      earnedAmount: (data['earnedAmount'] as num?)?.round() ?? 0,
      todayDeliveries: (data['todayDeliveries'] as num?)?.round() ?? 0,
      todayEarnings: (data['todayEarnings'] as num?)?.round() ?? 0,
    );
  }

  Future<List<DeliveryOrder>> getCompletedHistory() async {
    final res = await _api.get(
      '/partner/orders/history',
      query: const {'type': 'completed'},
    );
    final list = res.data as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(DeliveryOrder.fromJson)
        .toList();
  }

  Future<List<PayoutRecord>> getPayoutHistory() async {
    final res = await _api.get(
      '/partner/orders/history',
      query: const {'type': 'payouts'},
    );
    final list = res.data as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(PayoutRecord.fromJson)
        .toList();
  }

  Future<DirectionsRoute> getDirections({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
  }) async {
    final res = await _api.get(
      '/locations/directions',
      query: {
        'originLat': originLat.toString(),
        'originLng': originLng.toString(),
        'destLat': destLat.toString(),
        'destLng': destLng.toString(),
      },
    );
    return DirectionsRoute.fromJson(res.data as Map<String, dynamic>);
  }
}
