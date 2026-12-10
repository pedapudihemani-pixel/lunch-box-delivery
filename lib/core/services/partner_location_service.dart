import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../features/delivery/data/partner_delivery_repository.dart';
import '../config/maps_config.dart';

class PartnerLiveNavUpdate {
  const PartnerLiveNavUpdate({
    required this.position,
    this.etaMinutes,
    this.remainingKm,
    this.routePoints = const [],
  });

  final LatLng position;
  final int? etaMinutes;
  final double? remainingKm;
  final List<LatLng> routePoints;
}

/// Manages live GPS tracking and pushes `POST /partner/location`:
/// - every ~30s while on duty without an active trip
/// - every ~4s during an active trip (with `orderId`, `etaMinutes`, `remainingKm`)
/// Refreshes road polyline & ETA from `GET /locations/directions` every ~30s.
class PartnerLocationService {
  PartnerLocationService._();
  static final PartnerLocationService instance = PartnerLocationService._();

  final PartnerDeliveryRepository _repo = PartnerDeliveryRepository();
  final StreamController<PartnerLiveNavUpdate> _navController =
      StreamController<PartnerLiveNavUpdate>.broadcast();

  Stream<PartnerLiveNavUpdate> get navStream => _navController.stream;

  Timer? _pushTimer;
  Timer? _directionsTimer;
  StreamSubscription<Position>? _positionSub;

  LatLng? _lastPosition;
  LatLng? get lastPosition => _lastPosition;

  String? _activeOrderId;
  double? _destLat;
  double? _destLng;
  bool _isOnDuty = false;

  int? _lastEtaMinutes;
  double? _lastRemainingKm;
  List<LatLng> _lastRoutePoints = const [];

  PartnerLiveNavUpdate? get latestSnapshot => _lastPosition != null
      ? PartnerLiveNavUpdate(
          position: _lastPosition!,
          etaMinutes: _lastEtaMinutes,
          remainingKm: _lastRemainingKm,
          routePoints: _lastRoutePoints,
        )
      : null;

  /// Requests permission if needed and returns the current device GPS position.
  Future<LatLng?> getCurrentPosition() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return _lastPosition;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return _lastPosition;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 6),
        ),
      );
      _lastPosition = LatLng(pos.latitude, pos.longitude);
      return _lastPosition;
    } catch (_) {
      return _lastPosition;
    }
  }

  /// Configures GPS reporting for the current duty/trip state.
  Future<void> configure({
    required bool isOnDuty,
    String? activeOrderId,
    double? destLat,
    double? destLng,
  }) async {
    if (!isOnDuty) {
      stop();
      return;
    }

    final sameMode = _isOnDuty == isOnDuty &&
        _activeOrderId == activeOrderId &&
        _destLat == destLat &&
        _destLng == destLng;
    if (sameMode && _pushTimer != null) return;

    _isOnDuty = isOnDuty;
    final destChanged = _destLat != destLat || _destLng != destLng;
    _activeOrderId = activeOrderId;
    _destLat = destLat;
    _destLng = destLng;

    if (destChanged) {
      _lastRoutePoints = const [];
      _lastEtaMinutes = null;
      _lastRemainingKm = null;
    }

    await _ensurePositionStream();
    await getCurrentPosition();

    _pushTimer?.cancel();
    _directionsTimer?.cancel();

    final hasActiveTrip = activeOrderId != null && activeOrderId.isNotEmpty;
    final pushInterval =
        hasActiveTrip ? const Duration(seconds: 4) : const Duration(seconds: 30);

    if (hasActiveTrip && destLat != null && destLng != null) {
      unawaited(_refreshDirections());
      _directionsTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => unawaited(_refreshDirections()),
      );
    }

    unawaited(_pushLocationNow());
    _pushTimer = Timer.periodic(
      pushInterval,
      (_) => unawaited(_pushLocationNow()),
    );
  }

  Future<void> _ensurePositionStream() async {
    if (_positionSub != null) return;
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 8,
        ),
      ).listen(
        (pos) {
          _lastPosition = LatLng(pos.latitude, pos.longitude);
          _emitNavUpdate();
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  Future<void> _refreshDirections() async {
    final pos = _lastPosition ?? await getCurrentPosition();
    if (pos == null || _destLat == null || _destLng == null) return;
    if (_destLat == 0.0 && _destLng == 0.0) return;

    try {
      final route = await _repo.getDirections(
        originLat: pos.latitude,
        originLng: pos.longitude,
        destLat: _destLat!,
        destLng: _destLng!,
      );
      _lastEtaMinutes = route.durationMinutes;
      _lastRemainingKm = route.distanceKm;
      _lastRoutePoints = route.points;
      _emitNavUpdate();
    } catch (e) {
      debugPrint('Directions refresh failed: $e');
      // Compute straight-line fallback distance if directions temporarily unavailable
      final dist = MapsConfig.distanceKm(pos, LatLng(_destLat!, _destLng!));
      _lastRemainingKm = double.parse(dist.toStringAsFixed(1));
      _lastEtaMinutes = ((dist / 0.35).ceil()).clamp(1, 60);
      _emitNavUpdate();
    }
  }

  Future<void> _pushLocationNow() async {
    if (!_isOnDuty) return;
    final pos = _lastPosition ?? await getCurrentPosition();
    if (pos == null) return;

    try {
      await _repo.pushLocation(
        orderId: _activeOrderId,
        lat: pos.latitude,
        lng: pos.longitude,
        etaMinutes: _activeOrderId != null ? _lastEtaMinutes : null,
        remainingKm: _activeOrderId != null ? _lastRemainingKm : null,
      );
    } catch (_) {}
  }

  void _emitNavUpdate() {
    if (_lastPosition == null) return;
    _navController.add(
      PartnerLiveNavUpdate(
        position: _lastPosition!,
        etaMinutes: _lastEtaMinutes,
        remainingKm: _lastRemainingKm,
        routePoints: _lastRoutePoints,
      ),
    );
  }

  void stop() {
    _isOnDuty = false;
    _activeOrderId = null;
    _destLat = null;
    _destLng = null;
    _pushTimer?.cancel();
    _pushTimer = null;
    _directionsTimer?.cancel();
    _directionsTimer = null;
    _positionSub?.cancel();
    _positionSub = null;
  }
}
