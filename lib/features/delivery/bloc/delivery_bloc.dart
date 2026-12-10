import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/services/firestore_delivery_service.dart';
import '../../../core/services/partner_location_service.dart';
import '../data/models/delivery_models.dart';
import '../data/partner_delivery_repository.dart';

abstract class DeliveryEvent extends Equatable {
  const DeliveryEvent();
  @override
  List<Object?> get props => [];
}

class DeliverySessionStarted extends DeliveryEvent {
  const DeliverySessionStarted(this.partnerId);
  final String partnerId;
  @override
  List<Object?> get props => [partnerId];
}

class DeliverySessionCleared extends DeliveryEvent {
  const DeliverySessionCleared();
}

class DeliveryDashboardRefreshed extends DeliveryEvent {
  const DeliveryDashboardRefreshed();
}

class DeliveryHistoryLoaded extends DeliveryEvent {
  const DeliveryHistoryLoaded();
}

class PartnerOnlineToggled extends DeliveryEvent {
  const PartnerOnlineToggled(this.isOnDuty);
  final bool isOnDuty;
  @override
  List<Object?> get props => [isOnDuty];
}

class DeliveryOrderOpened extends DeliveryEvent {
  const DeliveryOrderOpened(this.orderId);
  final String orderId;
  @override
  List<Object?> get props => [orderId];
}

class DeliveryActiveClosed extends DeliveryEvent {
  const DeliveryActiveClosed();
}

class DeliveryOrderAccepted extends DeliveryEvent {
  const DeliveryOrderAccepted(this.orderId);
  final String orderId;
  @override
  List<Object?> get props => [orderId];
}

class PickupVerified extends DeliveryEvent {
  const PickupVerified({
    required this.orderId,
    required this.otp,
    required this.boxCount,
  });

  final String orderId;
  final String otp;
  final int boxCount;

  @override
  List<Object?> get props => [orderId, otp, boxCount];
}

class DeliveryCompleted extends DeliveryEvent {
  const DeliveryCompleted({
    required this.orderId,
    required this.otp,
    required this.handedOverTo,
  });

  final String orderId;
  final String otp;
  final String handedOverTo;

  @override
  List<Object?> get props => [orderId, otp, handedOverTo];
}

class DeliveryCompletedDismissed extends DeliveryEvent {
  const DeliveryCompletedDismissed();
}

class _PartnerOrdersSynced extends DeliveryEvent {
  const _PartnerOrdersSynced(this.orders);
  final List<DeliveryOrder> orders;
  @override
  List<Object?> get props => [orders];
}

class DeliveryState extends Equatable {
  const DeliveryState({
    this.isOnline = false,
    this.zone = '',
    this.rating = 0.0,
    this.todayPickups = 0,
    this.todayDeliveries = 0,
    this.todayEarnings = 0,
    this.demandZones = const [],
    this.newAssignments = const [],
    this.activeOrders = const [],
    this.completedOrders = const [],
    this.payouts = const [],
    this.selectedOrderId,
    this.completedOrderSummary,
    this.lastEarnedAmount = 0,
    this.lastHandedOverTo = '',
    this.isLoadingDashboard = false,
    this.isLoadingHistory = false,
    this.isMutating = false,
    this.errorMessage,
    this.infoMessage,
  });

  final bool isOnline;
  final String zone;
  final double rating;
  final int todayPickups;
  final int todayDeliveries;
  final int todayEarnings;
  final List<DemandZone> demandZones;
  final List<DeliveryOrder> newAssignments;
  final List<DeliveryOrder> activeOrders;
  final List<DeliveryOrder> completedOrders;
  final List<PayoutRecord> payouts;
  final String? selectedOrderId;
  final DeliveryOrder? completedOrderSummary;
  final int lastEarnedAmount;
  final String lastHandedOverTo;
  final bool isLoadingDashboard;
  final bool isLoadingHistory;
  final bool isMutating;
  final String? errorMessage;
  final String? infoMessage;

  List<DeliveryOrder> get presentOrders => [...newAssignments, ...activeOrders];

  DeliveryOrder? get selectedOrder {
    if (selectedOrderId == null) return null;
    for (final o in activeOrders) {
      if (o.orderId == selectedOrderId) return o;
    }
    for (final o in newAssignments) {
      if (o.orderId == selectedOrderId) return o;
    }
    return null;
  }

  /// Primary active order for chat / GPS when no specific order is open.
  DeliveryOrder? get primaryOrder {
    if (selectedOrder != null) return selectedOrder;
    if (activeOrders.isNotEmpty) return activeOrders.first;
    if (newAssignments.isNotEmpty) return newAssignments.first;
    return null;
  }

  bool get showingActiveFlow =>
      selectedOrder != null || completedOrderSummary != null;

  DeliveryState copyWith({
    bool? isOnline,
    String? zone,
    double? rating,
    int? todayPickups,
    int? todayDeliveries,
    int? todayEarnings,
    List<DemandZone>? demandZones,
    List<DeliveryOrder>? newAssignments,
    List<DeliveryOrder>? activeOrders,
    List<DeliveryOrder>? completedOrders,
    List<PayoutRecord>? payouts,
    String? selectedOrderId,
    bool clearSelectedOrder = false,
    DeliveryOrder? completedOrderSummary,
    bool clearCompletedSummary = false,
    int? lastEarnedAmount,
    String? lastHandedOverTo,
    bool? isLoadingDashboard,
    bool? isLoadingHistory,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return DeliveryState(
      isOnline: isOnline ?? this.isOnline,
      zone: zone ?? this.zone,
      rating: rating ?? this.rating,
      todayPickups: todayPickups ?? this.todayPickups,
      todayDeliveries: todayDeliveries ?? this.todayDeliveries,
      todayEarnings: todayEarnings ?? this.todayEarnings,
      demandZones: demandZones ?? this.demandZones,
      newAssignments: newAssignments ?? this.newAssignments,
      activeOrders: activeOrders ?? this.activeOrders,
      completedOrders: completedOrders ?? this.completedOrders,
      payouts: payouts ?? this.payouts,
      selectedOrderId: clearSelectedOrder
          ? null
          : (selectedOrderId ?? this.selectedOrderId),
      completedOrderSummary: clearCompletedSummary
          ? null
          : (completedOrderSummary ?? this.completedOrderSummary),
      lastEarnedAmount: lastEarnedAmount ?? this.lastEarnedAmount,
      lastHandedOverTo: lastHandedOverTo ?? this.lastHandedOverTo,
      isLoadingDashboard: isLoadingDashboard ?? this.isLoadingDashboard,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isMutating: isMutating ?? this.isMutating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }

  @override
  List<Object?> get props => [
        isOnline,
        zone,
        rating,
        todayPickups,
        todayDeliveries,
        todayEarnings,
        demandZones,
        newAssignments,
        activeOrders,
        completedOrders,
        payouts,
        selectedOrderId,
        completedOrderSummary,
        lastEarnedAmount,
        lastHandedOverTo,
        isLoadingDashboard,
        isLoadingHistory,
        isMutating,
        errorMessage,
        infoMessage,
      ];
}

class DeliveryBloc extends Bloc<DeliveryEvent, DeliveryState> {
  DeliveryBloc({PartnerDeliveryRepository? repository})
      : _repo = repository ?? PartnerDeliveryRepository(),
        super(const DeliveryState()) {
    on<DeliverySessionStarted>(_onSessionStarted);
    on<DeliverySessionCleared>(_onSessionCleared);
    on<DeliveryDashboardRefreshed>(_onDashboardRefreshed);
    on<DeliveryHistoryLoaded>(_onHistoryLoaded);
    on<PartnerOnlineToggled>(_onOnlineToggled);
    on<DeliveryOrderOpened>(_onOrderOpened);
    on<DeliveryActiveClosed>(_onActiveClosed);
    on<DeliveryOrderAccepted>(_onOrderAccepted);
    on<PickupVerified>(_onPickupVerified);
    on<DeliveryCompleted>(_onDeliveryCompleted);
    on<DeliveryCompletedDismissed>(_onCompletedDismissed);
    on<_PartnerOrdersSynced>(_onOrdersSynced);
  }

  final PartnerDeliveryRepository _repo;
  StreamSubscription<List<DeliveryOrder>>? _ordersSub;
  Timer? _pollTimer;

  @override
  Future<void> close() {
    _ordersSub?.cancel();
    _pollTimer?.cancel();
    PartnerLocationService.instance.stop();
    return super.close();
  }

  Future<void> _onSessionStarted(
    DeliverySessionStarted event,
    Emitter<DeliveryState> emit,
  ) async {
    _ordersSub?.cancel();
    _pollTimer?.cancel();
    if (event.partnerId.isNotEmpty) {
      _ordersSub = FirestoreDeliveryService.instance
          .watchPartnerOrders(event.partnerId)
          .listen((orders) {
        if (orders.isEmpty) return;
        add(_PartnerOrdersSynced(orders));
      });
      _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
        try {
          final present = await _repo.getPresentOrders();
          add(_PartnerOrdersSynced(
            [...present.newAssignments, ...present.activeOrders],
          ));
        } catch (_) {}
      });
    }
    await _loadDashboard(emit);
    await _loadHistory(emit);
  }

  void _onSessionCleared(
    DeliverySessionCleared event,
    Emitter<DeliveryState> emit,
  ) {
    _ordersSub?.cancel();
    _ordersSub = null;
    _pollTimer?.cancel();
    _pollTimer = null;
    PartnerLocationService.instance.stop();
    emit(const DeliveryState());
  }

  Future<void> _onDashboardRefreshed(
    DeliveryDashboardRefreshed event,
    Emitter<DeliveryState> emit,
  ) async {
    await _loadDashboard(emit);
  }

  Future<void> _loadDashboard(Emitter<DeliveryState> emit) async {
    emit(state.copyWith(isLoadingDashboard: true, clearError: true));
    try {
      final data = await _repo.getDashboard();
      emit(state.copyWith(
        isLoadingDashboard: false,
        isOnline: data.isOnDuty,
        zone: data.zone,
        rating: data.rating,
        todayPickups: data.todayPickups,
        todayDeliveries: data.todayDeliveries,
        todayEarnings: data.todayEarnings,
        demandZones: data.demandZones,
        newAssignments: data.newAssignments,
        activeOrders: data.activeOrders,
        clearError: true,
      ));
      _syncLocationTracking();
    } catch (e) {
      emit(state.copyWith(
        isLoadingDashboard: false,
        errorMessage: ApiException.messageOf(e),
      ));
    }
  }

  Future<void> _onHistoryLoaded(
    DeliveryHistoryLoaded event,
    Emitter<DeliveryState> emit,
  ) async {
    await _loadHistory(emit);
  }

  Future<void> _loadHistory(Emitter<DeliveryState> emit) async {
    emit(state.copyWith(isLoadingHistory: true));
    try {
      final results = await Future.wait([
        _repo.getCompletedHistory(),
        _repo.getPayoutHistory(),
      ]);
      emit(state.copyWith(
        isLoadingHistory: false,
        completedOrders: results[0] as List<DeliveryOrder>,
        payouts: results[1] as List<PayoutRecord>,
      ));
    } catch (_) {
      emit(state.copyWith(isLoadingHistory: false));
    }
  }

  void _onOrdersSynced(
    _PartnerOrdersSynced event,
    Emitter<DeliveryState> emit,
  ) {
    final assigned = event.orders.where((o) => o.isAssigned).toList();
    final active = event.orders.where((o) => o.isActiveTrip).toList();
    final delivered = event.orders.where((o) => o.isDelivered).toList();

    final keepSelected = state.selectedOrderId != null &&
        [...assigned, ...active]
            .any((o) => o.orderId == state.selectedOrderId);

    emit(state.copyWith(
      newAssignments: assigned,
      activeOrders: active,
      completedOrders:
          delivered.isNotEmpty ? delivered : state.completedOrders,
      clearSelectedOrder: !keepSelected,
      clearInfo: true,
      clearError: true,
    ));
    _syncLocationTracking();
  }

  Future<void> _onOnlineToggled(
    PartnerOnlineToggled event,
    Emitter<DeliveryState> emit,
  ) async {
    final previousOnline = state.isOnline;
    emit(state.copyWith(
      isOnline: event.isOnDuty,
      isMutating: true,
      clearError: true,
      clearInfo: true,
    ));
    try {
      final pos = PartnerLocationService.instance.lastPosition;
      final res = await _repo.setDutyStatus(
        isOnDuty: event.isOnDuty,
        lat: pos?.latitude,
        lng: pos?.longitude,
      );
      emit(state.copyWith(
        isMutating: false,
        isOnline: res.isOnDuty,
        clearInfo: true,
      ));
      _syncLocationTracking();
    } catch (e) {
      emit(state.copyWith(
        isOnline: previousOnline,
        isMutating: false,
        errorMessage: ApiException.messageOf(e),
      ));
    }
  }

  void _onOrderOpened(
    DeliveryOrderOpened event,
    Emitter<DeliveryState> emit,
  ) {
    emit(state.copyWith(
      selectedOrderId: event.orderId,
      clearCompletedSummary: true,
      clearError: true,
      clearInfo: true,
    ));
    _syncLocationTracking();
  }

  void _onActiveClosed(
    DeliveryActiveClosed event,
    Emitter<DeliveryState> emit,
  ) {
    emit(state.copyWith(
      clearSelectedOrder: true,
      clearCompletedSummary: true,
      clearError: true,
      clearInfo: true,
    ));
    _syncLocationTracking();
  }

  Future<void> _onOrderAccepted(
    DeliveryOrderAccepted event,
    Emitter<DeliveryState> emit,
  ) async {
    emit(state.copyWith(isMutating: true, clearError: true, clearInfo: true));
    try {
      await _repo.acceptOrder(event.orderId);
      final moved = state.newAssignments
          .where((o) => o.orderId == event.orderId)
          .firstOrNull;
      final updatedNew = state.newAssignments
          .where((o) => o.orderId != event.orderId)
          .toList();
      final updatedActive = [
        if (moved != null) moved.copyWith(status: 'arriving_pickup'),
        ...state.activeOrders.where((o) => o.orderId != event.orderId),
      ];
      emit(state.copyWith(
        isMutating: false,
        newAssignments: updatedNew,
        activeOrders: updatedActive,
        selectedOrderId: event.orderId,
        infoMessage: 'Order #${event.orderId} accepted',
      ));
      _syncLocationTracking();
      // Refresh in background to stay in sync with server
      unawaited(_repo.getDashboard().then((_) {}).catchError((_) {}));
    } catch (e) {
      emit(state.copyWith(
        isMutating: false,
        errorMessage: ApiException.messageOf(e),
      ));
    }
  }

  Future<void> _onPickupVerified(
    PickupVerified event,
    Emitter<DeliveryState> emit,
  ) async {
    final otp = event.otp.trim();
    if (otp.length != 4) {
      emit(state.copyWith(
        errorMessage: 'Enter the 4-digit Pickup OTP',
        clearInfo: true,
      ));
      return;
    }

    emit(state.copyWith(isMutating: true, clearError: true, clearInfo: true));
    try {
      final pickups = await _repo.verifyPickup(
        orderId: event.orderId,
        otp: otp,
        boxCount: event.boxCount,
      );
      final updatedActive = state.activeOrders.map((o) {
        if (o.orderId == event.orderId) {
          return o.copyWith(status: 'in_transit');
        }
        return o;
      }).toList();
      emit(state.copyWith(
        isMutating: false,
        todayPickups: pickups ?? (state.todayPickups + 1),
        activeOrders: updatedActive,
        infoMessage: 'Pickup verified! Proceed to drop location.',
      ));
      _syncLocationTracking();
    } catch (e) {
      emit(state.copyWith(
        isMutating: false,
        errorMessage: ApiException.messageOf(e),
      ));
    }
  }

  Future<void> _onDeliveryCompleted(
    DeliveryCompleted event,
    Emitter<DeliveryState> emit,
  ) async {
    final otp = event.otp.trim();
    final targetOrder = state.activeOrders
        .where((o) => o.orderId == event.orderId)
        .firstOrNull;

    emit(state.copyWith(isMutating: true, clearError: true, clearInfo: true));
    try {
      final pos = await PartnerLocationService.instance.getCurrentPosition();
      final lat = pos?.latitude ?? targetOrder?.dropAddress.lat ?? 17.7413;
      final lng = pos?.longitude ?? targetOrder?.dropAddress.lng ?? 83.3338;

      final result = await _repo.completeDelivery(
        orderId: event.orderId,
        otp: otp,
        handedOverTo: event.handedOverTo,
        lat: lat,
        lng: lng,
      );

      final remainingActive = state.activeOrders
          .where((o) => o.orderId != event.orderId)
          .toList();
      final deliveredOrder = targetOrder?.copyWith(
        status: 'delivered',
        handedOverTo: result.handedOverTo,
        deliveredAt: DateTime.now(),
      );

      emit(state.copyWith(
        isMutating: false,
        activeOrders: remainingActive,
        completedOrders: [
          ?deliveredOrder,
          ...state.completedOrders.where((o) => o.orderId != event.orderId),
        ],
        todayDeliveries: result.todayDeliveries,
        todayEarnings: result.todayEarnings,
        clearSelectedOrder: true,
        completedOrderSummary: deliveredOrder,
        lastEarnedAmount: result.earnedAmount,
        lastHandedOverTo: result.handedOverTo,
      ));
      _syncLocationTracking();
    } catch (e) {
      emit(state.copyWith(
        isMutating: false,
        errorMessage: ApiException.messageOf(e),
      ));
    }
  }

  void _onCompletedDismissed(
    DeliveryCompletedDismissed event,
    Emitter<DeliveryState> emit,
  ) {
    emit(state.copyWith(
      clearCompletedSummary: true,
      clearSelectedOrder: true,
      clearError: true,
      clearInfo: true,
    ));
  }

  void _syncLocationTracking() {
    if (!state.isOnline) {
      PartnerLocationService.instance.stop();
      return;
    }

    final active = state.selectedOrder?.isActiveTrip == true
        ? state.selectedOrder
        : (state.activeOrders.isNotEmpty ? state.activeOrders.first : null);

    if (active != null) {
      final dest =
          active.isArrivingPickup ? active.pickupAddress : active.dropAddress;
      unawaited(PartnerLocationService.instance.configure(
        isOnDuty: true,
        activeOrderId: active.orderId,
        destLat: dest.hasCoordinates ? dest.lat : null,
        destLng: dest.hasCoordinates ? dest.lng : null,
      ));
    } else {
      unawaited(PartnerLocationService.instance.configure(isOnDuty: true));
    }
  }
}
