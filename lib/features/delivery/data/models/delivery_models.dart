import 'package:equatable/equatable.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Allowed `handedOverTo` values from API_CONTRACT.md.
const List<String> kHandedOverToOptions = [
  'School Gate / Watchman',
  'Student',
  'School Reception',
];

double _toDouble(dynamic value, [double fallback = 0.0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int _toInt(dynamic value, [int fallback = 0]) {
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

bool _toBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}

String _toStr(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  return null;
}

class PartnerProfile extends Equatable {
  const PartnerProfile({
    required this.id,
    required this.partnerCode,
    required this.partnerName,
    required this.phone,
    this.email = '',
    this.avatarUrl = '',
    this.zone = '',
    this.vehicleType = '',
    this.vehicleNumber = '',
    this.upiId = '',
    this.rating = 0.0,
    this.ratingCount = 0,
    this.isOnDuty = false,
    this.isActive = true,
    this.todayPickups = 0,
    this.todayDeliveries = 0,
    this.todayEarnings = 0,
    this.totalDeliveries = 0,
  });

  final String id;
  final String partnerCode;
  final String partnerName;
  final String phone;
  final String email;
  final String avatarUrl;
  final String zone;
  final String vehicleType;
  final String vehicleNumber;
  final String upiId;
  final double rating;
  final int ratingCount;
  final bool isOnDuty;
  final bool isActive;
  final int todayPickups;
  final int todayDeliveries;
  final int todayEarnings;
  final int totalDeliveries;

  factory PartnerProfile.fromJson(Map<String, dynamic> json) {
    return PartnerProfile(
      id: _toStr(json['id']),
      partnerCode: _toStr(json['partnerCode']),
      partnerName: _toStr(json['partnerName']),
      phone: _toStr(json['phone']),
      email: _toStr(json['email']),
      avatarUrl: _toStr(json['avatarUrl']),
      zone: _toStr(json['zone']),
      vehicleType: _toStr(json['vehicleType']),
      vehicleNumber: _toStr(json['vehicleNumber']),
      upiId: _toStr(json['upiId']),
      rating: _toDouble(json['rating']),
      ratingCount: _toInt(json['ratingCount']),
      isOnDuty: _toBool(json['isOnDuty']),
      isActive: _toBool(json['isActive'], true),
      todayPickups: _toInt(json['todayPickups']),
      todayDeliveries: _toInt(json['todayDeliveries']),
      todayEarnings: _toInt(json['todayEarnings']),
      totalDeliveries: _toInt(json['totalDeliveries']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'partnerCode': partnerCode,
        'partnerName': partnerName,
        'phone': phone,
        'email': email,
        'avatarUrl': avatarUrl,
        'zone': zone,
        'vehicleType': vehicleType,
        'vehicleNumber': vehicleNumber,
        'upiId': upiId,
        'rating': rating,
        'ratingCount': ratingCount,
        'isOnDuty': isOnDuty,
        'isActive': isActive,
        'todayPickups': todayPickups,
        'todayDeliveries': todayDeliveries,
        'todayEarnings': todayEarnings,
        'totalDeliveries': totalDeliveries,
      };

  PartnerProfile copyWith({
    String? partnerName,
    String? email,
    String? avatarUrl,
    String? zone,
    String? vehicleType,
    String? vehicleNumber,
    String? upiId,
    double? rating,
    int? ratingCount,
    bool? isOnDuty,
    bool? isActive,
    int? todayPickups,
    int? todayDeliveries,
    int? todayEarnings,
    int? totalDeliveries,
  }) {
    return PartnerProfile(
      id: id,
      partnerCode: partnerCode,
      partnerName: partnerName ?? this.partnerName,
      phone: phone,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      zone: zone ?? this.zone,
      vehicleType: vehicleType ?? this.vehicleType,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      upiId: upiId ?? this.upiId,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      isOnDuty: isOnDuty ?? this.isOnDuty,
      isActive: isActive ?? this.isActive,
      todayPickups: todayPickups ?? this.todayPickups,
      todayDeliveries: todayDeliveries ?? this.todayDeliveries,
      todayEarnings: todayEarnings ?? this.todayEarnings,
      totalDeliveries: totalDeliveries ?? this.totalDeliveries,
    );
  }

  String get firstName {
    final trimmed = partnerName.trim();
    if (trimmed.isEmpty) return 'Partner';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  @override
  List<Object?> get props => [
        id,
        partnerCode,
        partnerName,
        phone,
        email,
        avatarUrl,
        zone,
        vehicleType,
        vehicleNumber,
        upiId,
        rating,
        ratingCount,
        isOnDuty,
        isActive,
        todayPickups,
        todayDeliveries,
        todayEarnings,
        totalDeliveries,
      ];
}

class OrderAddress extends Equatable {
  const OrderAddress({
    required this.label,
    required this.area,
    this.landmark = '',
    required this.lat,
    required this.lng,
  });

  final String label;
  final String area;
  final String landmark;
  final double lat;
  final double lng;

  factory OrderAddress.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const OrderAddress(label: '', area: '', lat: 0, lng: 0);
    }
    return OrderAddress(
      label: _toStr(json['label']),
      area: _toStr(json['area']),
      landmark: _toStr(json['landmark']),
      lat: _toDouble(json['lat']),
      lng: _toDouble(json['lng']),
    );
  }

  LatLng get latLng => LatLng(lat, lng);

  bool get hasCoordinates => lat != 0.0 || lng != 0.0;

  String get displayTitle => label.isNotEmpty ? label : area;

  String get displayFull {
    final parts = <String>[
      if (label.isNotEmpty) label,
      if (area.isNotEmpty && area != label) area,
      if (landmark.isNotEmpty) landmark,
    ];
    return parts.join(' · ');
  }

  @override
  List<Object?> get props => [label, area, landmark, lat, lng];
}

class OrderLiveLocation extends Equatable {
  const OrderLiveLocation({
    required this.lat,
    required this.lng,
    this.etaMinutes = 0,
    this.remainingKm = 0.0,
    this.updatedAt,
  });

  final double lat;
  final double lng;
  final int etaMinutes;
  final double remainingKm;
  final DateTime? updatedAt;

  factory OrderLiveLocation.fromJson(Map<String, dynamic> json) {
    return OrderLiveLocation(
      lat: _toDouble(json['lat']),
      lng: _toDouble(json['lng']),
      etaMinutes: _toInt(json['etaMinutes']),
      remainingKm: _toDouble(json['remainingKm']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  LatLng get latLng => LatLng(lat, lng);

  @override
  List<Object?> get props => [lat, lng, etaMinutes, remainingKm, updatedAt];
}

class OrderPacking extends Equatable {
  const OrderPacking({
    required this.verified,
    this.notes = '',
    this.verifiedAt,
  });

  final bool verified;
  final String notes;
  final DateTime? verifiedAt;

  factory OrderPacking.fromJson(Map<String, dynamic> json) {
    return OrderPacking(
      verified: _toBool(json['verified']),
      notes: _toStr(json['notes']),
      verifiedAt: _parseDate(json['verifiedAt']),
    );
  }

  @override
  List<Object?> get props => [verified, notes, verifiedAt];
}

/// Shared Order model matching both REST API responses and Firestore `orders/{orderId}`.
class DeliveryOrder extends Equatable {
  const DeliveryOrder({
    required this.orderId,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    this.partnerId,
    required this.status,
    required this.pickupAddress,
    required this.dropAddress,
    this.dropTag = '',
    this.dabbaType = '',
    this.weightKg = 1.0,
    this.boxCount = 1,
    this.recipientName = '',
    this.recipientPhone = '',
    this.classroomNote = '',
    this.timeSlot = '',
    this.paymentMethod = '',
    this.paymentCollectionPoint = '',
    this.paymentStatus = 'pending',
    this.planType = '',
    this.fare = 0,
    this.partnerEarnings = 0,
    this.distanceKm = 0.0,
    this.estimatedMinutes = 0,
    this.live,
    this.packing,
    this.handedOverTo,
    this.createdAt,
    this.updatedAt,
    this.deliveredAt,
  });

  final String orderId;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String? partnerId;
  final String status;
  final OrderAddress pickupAddress;
  final OrderAddress dropAddress;
  final String dropTag;
  final String dabbaType;
  final double weightKg;
  final int boxCount;
  final String recipientName;
  final String recipientPhone;
  final String classroomNote;
  final String timeSlot;
  final String paymentMethod;
  final String paymentCollectionPoint;
  final String paymentStatus;
  final String planType;
  final int fare;
  final int partnerEarnings;
  final double distanceKm;
  final int estimatedMinutes;
  final OrderLiveLocation? live;
  final OrderPacking? packing;
  final String? handedOverTo;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deliveredAt;

  factory DeliveryOrder.fromJson(Map<String, dynamic> json) {
    final timeline = json['timeline'] is Map<String, dynamic>
        ? json['timeline'] as Map<String, dynamic>
        : null;
    final pickupRaw = json['pickupAddress'] is Map<String, dynamic>
        ? json['pickupAddress'] as Map<String, dynamic>
        : null;
    final dropRaw = json['dropAddress'] is Map<String, dynamic>
        ? json['dropAddress'] as Map<String, dynamic>
        : null;
    final liveRaw = json['live'] is Map<String, dynamic>
        ? json['live'] as Map<String, dynamic>
        : null;
    final packingRaw = json['packing'] is Map<String, dynamic>
        ? json['packing'] as Map<String, dynamic>
        : null;

    return DeliveryOrder(
      orderId: _toStr(json['orderId'], _toStr(json['id'])),
      customerId: _toStr(json['customerId']),
      customerName: _toStr(json['customerName'], 'Customer'),
      customerPhone: _toStr(json['customerPhone']),
      partnerId: json['partnerId']?.toString(),
      status: _toStr(json['status']),
      pickupAddress: OrderAddress.fromJson(pickupRaw),
      dropAddress: OrderAddress.fromJson(dropRaw),
      dropTag: _toStr(json['dropTag']),
      dabbaType: _toStr(json['dabbaType']),
      weightKg: _toDouble(json['weightKg'], 1.0),
      boxCount: _toInt(json['boxCount'], 1),
      recipientName: _toStr(json['recipientName']),
      recipientPhone: _toStr(json['recipientPhone']),
      classroomNote: _toStr(json['classroomNote']),
      timeSlot: _toStr(json['timeSlot']),
      paymentMethod: _toStr(json['paymentMethod']),
      paymentCollectionPoint: _toStr(json['paymentCollectionPoint']),
      paymentStatus: _toStr(json['paymentStatus'], 'pending'),
      planType: _toStr(json['planType']),
      fare: _toInt(json['fare']),
      partnerEarnings: _toInt(json['partnerEarnings']),
      distanceKm: _toDouble(json['distanceKm']),
      estimatedMinutes: _toInt(json['estimatedMinutes']),
      live: liveRaw != null ? OrderLiveLocation.fromJson(liveRaw) : null,
      packing: packingRaw != null ? OrderPacking.fromJson(packingRaw) : null,
      handedOverTo: json['handedOverTo']?.toString(),
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
      deliveredAt: _parseDate(timeline?['deliveredAt'] ?? json['deliveredAt']),
    );
  }

  bool get isAssigned => status == 'assigned';
  bool get isArrivingPickup => status == 'arriving_pickup';
  bool get isInTransit => status == 'in_transit';
  bool get isDelivered => status == 'delivered';
  bool get isCancelled => status == 'cancelled';
  bool get isActiveTrip => isArrivingPickup || isInTransit;
  bool get isChatAllowed => isAssigned || isArrivingPickup || isInTransit;
  bool get isCod => paymentMethod.toLowerCase().contains('cash');

  String get statusLabel => switch (status) {
        'assigned' => 'New Assignment',
        'arriving_pickup' => 'Arriving at Pickup',
        'in_transit' => 'In Transit to Drop',
        'delivered' => 'Delivered',
        'cancelled' => 'Cancelled',
        _ => status,
      };

  DeliveryOrder copyWith({
    String? status,
    String? handedOverTo,
    OrderLiveLocation? live,
    String? paymentStatus,
    DateTime? deliveredAt,
  }) {
    return DeliveryOrder(
      orderId: orderId,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      partnerId: partnerId,
      status: status ?? this.status,
      pickupAddress: pickupAddress,
      dropAddress: dropAddress,
      dropTag: dropTag,
      dabbaType: dabbaType,
      weightKg: weightKg,
      boxCount: boxCount,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      classroomNote: classroomNote,
      timeSlot: timeSlot,
      paymentMethod: paymentMethod,
      paymentCollectionPoint: paymentCollectionPoint,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      planType: planType,
      fare: fare,
      partnerEarnings: partnerEarnings,
      distanceKm: distanceKm,
      estimatedMinutes: estimatedMinutes,
      live: live ?? this.live,
      packing: packing,
      handedOverTo: handedOverTo ?? this.handedOverTo,
      createdAt: createdAt,
      updatedAt: updatedAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
    );
  }

  @override
  List<Object?> get props => [
        orderId,
        customerId,
        customerName,
        customerPhone,
        partnerId,
        status,
        pickupAddress,
        dropAddress,
        dropTag,
        dabbaType,
        weightKg,
        boxCount,
        recipientName,
        recipientPhone,
        classroomNote,
        timeSlot,
        paymentMethod,
        paymentCollectionPoint,
        paymentStatus,
        planType,
        fare,
        partnerEarnings,
        distanceKm,
        estimatedMinutes,
        live,
        packing,
        handedOverTo,
        createdAt,
        updatedAt,
        deliveredAt,
      ];
}

class DemandZone extends Equatable {
  const DemandZone({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.radiusMeters,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
  final double radiusMeters;

  factory DemandZone.fromJson(Map<String, dynamic> json) {
    return DemandZone(
      id: _toStr(json['id']),
      name: _toStr(json['name']),
      lat: _toDouble(json['lat']),
      lng: _toDouble(json['lng']),
      radiusMeters: _toDouble(json['radiusMeters'], 500),
    );
  }

  LatLng get center => LatLng(lat, lng);

  @override
  List<Object?> get props => [id, name, lat, lng, radiusMeters];
}

class PartnerDashboardData extends Equatable {
  const PartnerDashboardData({
    required this.isOnDuty,
    required this.zone,
    required this.rating,
    required this.todayPickups,
    required this.todayDeliveries,
    required this.todayEarnings,
    required this.demandZones,
    required this.newAssignments,
    required this.activeOrders,
  });

  final bool isOnDuty;
  final String zone;
  final double rating;
  final int todayPickups;
  final int todayDeliveries;
  final int todayEarnings;
  final List<DemandZone> demandZones;
  final List<DeliveryOrder> newAssignments;
  final List<DeliveryOrder> activeOrders;

  factory PartnerDashboardData.fromJson(Map<String, dynamic> json) {
    final zonesList = (json['demandZones'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(DemandZone.fromJson)
        .toList();
    final assignmentsList =
        (json['newAssignments'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(DeliveryOrder.fromJson)
            .toList();
    final activeList = (json['activeOrders'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(DeliveryOrder.fromJson)
        .toList();

    return PartnerDashboardData(
      isOnDuty: _toBool(json['isOnDuty']),
      zone: _toStr(json['zone']),
      rating: _toDouble(json['rating']),
      todayPickups: _toInt(json['todayPickups']),
      todayDeliveries: _toInt(json['todayDeliveries']),
      todayEarnings: _toInt(json['todayEarnings']),
      demandZones: zonesList,
      newAssignments: assignmentsList,
      activeOrders: activeList,
    );
  }

  @override
  List<Object?> get props => [
        isOnDuty,
        zone,
        rating,
        todayPickups,
        todayDeliveries,
        todayEarnings,
        demandZones,
        newAssignments,
        activeOrders,
      ];
}

class PayoutRecord extends Equatable {
  const PayoutRecord({
    required this.payoutId,
    required this.amount,
    required this.upiId,
    required this.status,
    this.referenceId = '',
    this.note = '',
    this.createdAt,
    this.updatedAt,
  });

  final String payoutId;
  final int amount;
  final String upiId;
  final String status;
  final String referenceId;
  final String note;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory PayoutRecord.fromJson(Map<String, dynamic> json) {
    return PayoutRecord(
      payoutId: _toStr(json['payoutId'], _toStr(json['id'])),
      amount: _toInt(json['amount']),
      upiId: _toStr(json['upiId']),
      status: _toStr(json['status'], 'processing'),
      referenceId: _toStr(json['referenceId']),
      note: _toStr(json['note']),
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  @override
  List<Object?> get props =>
      [payoutId, amount, upiId, status, referenceId, note, createdAt, updatedAt];
}

class WeeklyActivityBar extends Equatable {
  const WeeklyActivityBar({
    required this.day,
    required this.date,
    required this.amount,
    required this.deliveries,
    required this.ratio,
    required this.isToday,
  });

  final String day;
  final String date;
  final int amount;
  final int deliveries;
  final double ratio;
  final bool isToday;

  factory WeeklyActivityBar.fromJson(Map<String, dynamic> json) {
    return WeeklyActivityBar(
      day: _toStr(json['day']),
      date: _toStr(json['date']),
      amount: _toInt(json['amount']),
      deliveries: _toInt(json['deliveries']),
      ratio: _toDouble(json['ratio']).clamp(0.0, 1.0),
      isToday: _toBool(json['isToday']),
    );
  }

  @override
  List<Object?> get props => [day, date, amount, deliveries, ratio, isToday];
}

class EarningsSummary extends Equatable {
  const EarningsSummary({
    required this.period,
    required this.totalEarnings,
    required this.deliveriesCompleted,
    required this.rating,
    required this.upiId,
    required this.availableBalance,
    required this.totalWithdrawn,
    required this.pendingWithdrawals,
    required this.weeklyGrowthPercent,
    required this.weeklyActivity,
  });

  final String period;
  final int totalEarnings;
  final int deliveriesCompleted;
  final double rating;
  final String upiId;
  final int availableBalance;
  final int totalWithdrawn;
  final int pendingWithdrawals;
  final int weeklyGrowthPercent;
  final List<WeeklyActivityBar> weeklyActivity;

  factory EarningsSummary.fromJson(Map<String, dynamic> json) {
    final bars = (json['weeklyActivity'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(WeeklyActivityBar.fromJson)
        .toList();
    return EarningsSummary(
      period: _toStr(json['period'], 'today'),
      totalEarnings: _toInt(json['totalEarnings']),
      deliveriesCompleted: _toInt(json['deliveriesCompleted']),
      rating: _toDouble(json['rating']),
      upiId: _toStr(json['upiId']),
      availableBalance: _toInt(json['availableBalance']),
      totalWithdrawn: _toInt(json['totalWithdrawn']),
      pendingWithdrawals: _toInt(json['pendingWithdrawals']),
      weeklyGrowthPercent: _toInt(json['weeklyGrowthPercent']),
      weeklyActivity: bars,
    );
  }

  @override
  List<Object?> get props => [
        period,
        totalEarnings,
        deliveriesCompleted,
        rating,
        upiId,
        availableBalance,
        totalWithdrawn,
        pendingWithdrawals,
        weeklyGrowthPercent,
        weeklyActivity,
      ];
}

class DirectionsRoute extends Equatable {
  const DirectionsRoute({
    required this.distanceKm,
    required this.durationMinutes,
    required this.points,
  });

  final double distanceKm;
  final int durationMinutes;
  final List<LatLng> points;

  factory DirectionsRoute.fromJson(Map<String, dynamic> json) {
    final rawPts = json['points'] as List<dynamic>? ?? const [];
    final pts = <LatLng>[];
    for (final p in rawPts) {
      if (p is List && p.length >= 2) {
        pts.add(LatLng(_toDouble(p[0]), _toDouble(p[1])));
      }
    }
    return DirectionsRoute(
      distanceKm: _toDouble(json['distanceKm']),
      durationMinutes: _toInt(json['durationMinutes']),
      points: pts,
    );
  }

  @override
  List<Object?> get props => [distanceKm, durationMinutes, points];
}
