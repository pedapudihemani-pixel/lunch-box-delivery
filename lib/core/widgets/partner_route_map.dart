import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../features/delivery/data/models/delivery_models.dart';
import '../config/maps_config.dart';
import '../services/partner_location_service.dart';
import '../theme/app_colors.dart';

/// Live Google Map navigation view for active delivery trips.
/// Displays real partner GPS, real destination marker, and real road route
/// polyline fetched from `GET /locations/directions`.
class PartnerRouteMap extends StatefulWidget {
  const PartnerRouteMap({
    super.key,
    required this.order,
    required this.isPickup,
    this.height = 300,
    this.onOpenExternalMaps,
  });

  final DeliveryOrder order;
  final bool isPickup;
  final double height;
  final VoidCallback? onOpenExternalMaps;

  @override
  State<PartnerRouteMap> createState() => _PartnerRouteMapState();
}

class _PartnerRouteMapState extends State<PartnerRouteMap> {
  GoogleMapController? _controller;
  StreamSubscription<PartnerLiveNavUpdate>? _navSub;

  LatLng? _partnerPos;
  List<LatLng> _routePoints = const [];
  int? _etaMinutes;
  double? _remainingKm;

  BitmapDescriptor? _destIcon;
  BitmapDescriptor? _bikeIcon;

  LatLng get _destinationLatLng {
    final addr = widget.isPickup
        ? widget.order.pickupAddress
        : widget.order.dropAddress;
    return addr.hasCoordinates ? addr.latLng : MapsConfig.vizagCenter;
  }

  String get _destinationTitle {
    final addr = widget.isPickup
        ? widget.order.pickupAddress
        : widget.order.dropAddress;
    return addr.displayTitle;
  }

  @override
  void initState() {
    super.initState();
    final snap = PartnerLocationService.instance.latestSnapshot;
    if (snap != null) {
      _partnerPos = snap.position;
      _routePoints = snap.routePoints;
      _etaMinutes = snap.etaMinutes;
      _remainingKm = snap.remainingKm;
    } else if (widget.order.live != null) {
      _partnerPos = widget.order.live!.latLng;
      _etaMinutes = widget.order.live!.etaMinutes;
      _remainingKm = widget.order.live!.remainingKm;
    }
    _loadMarkers();
    _navSub = PartnerLocationService.instance.navStream.listen((update) {
      if (!mounted) return;
      final hadRoute = _routePoints.isNotEmpty;
      setState(() {
        _partnerPos = update.position;
        if (update.routePoints.isNotEmpty) {
          _routePoints = update.routePoints;
        }
        _etaMinutes = update.etaMinutes ?? _etaMinutes;
        _remainingKm = update.remainingKm ?? _remainingKm;
      });
      if (!hadRoute && update.routePoints.length >= 2) {
        unawaited(_fitCamera());
      }
    });
  }

  @override
  void didUpdateWidget(covariant PartnerRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPickup != widget.isPickup ||
        oldWidget.order.orderId != widget.order.orderId) {
      setState(() {
        _routePoints = const [];
      });
      unawaited(_fitCamera());
    }
  }

  @override
  void dispose() {
    _navSub?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _loadMarkers() async {
    final dest = await MapsConfig.createPinMarker(
      fillColor: widget.isPickup ? AppColors.teal : AppColors.coral,
      icon: widget.isPickup
          ? Icons.radio_button_checked_rounded
          : Icons.location_on_rounded,
    );
    final bike = await MapsConfig.createPinMarker(
      fillColor: AppColors.primary,
      icon: Icons.two_wheeler_rounded,
      size: 106,
      showPulseRing: true,
    );
    if (!mounted) return;
    setState(() {
      _destIcon = dest;
      _bikeIcon = bike;
    });
  }

  Future<void> _fitCamera() async {
    final ctrl = _controller;
    if (ctrl == null) return;
    final pts = <LatLng>[
      ..._routePoints,
      ?_partnerPos,
      _destinationLatLng,
    ];
    if (pts.length < 2) {
      await ctrl.animateCamera(
        CameraUpdate.newLatLngZoom(_destinationLatLng, 14.8),
      );
      return;
    }
    final bounds = MapsConfig.boundsFromPoints(pts);
    await ctrl.animateCamera(CameraUpdate.newLatLngBounds(bounds, 75));
  }

  Future<void> _focusBike() async {
    final target = _partnerPos ?? _destinationLatLng;
    await _controller?.animateCamera(
      CameraUpdate.newLatLngZoom(target, 15.4),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dest = _destinationLatLng;
    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('nav_dest'),
        position: dest,
        icon: _destIcon ??
            BitmapDescriptor.defaultMarkerWithHue(
              widget.isPickup
                  ? BitmapDescriptor.hueAzure
                  : BitmapDescriptor.hueRed,
            ),
        infoWindow: InfoWindow(title: _destinationTitle),
      ),
      if (_partnerPos != null)
        Marker(
          markerId: const MarkerId('nav_bike'),
          position: _partnerPos!,
          icon: _bikeIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          anchor: const Offset(0.5, 0.5),
          infoWindow: const InfoWindow(title: 'Your Live Location'),
        ),
    };

    final polylines = <Polyline>{
      if (_routePoints.length >= 2)
        Polyline(
          polylineId: const PolylineId('road_route'),
          points: _routePoints,
          color: AppColors.primary,
          width: 5,
        )
      else if (_partnerPos != null)
        Polyline(
          polylineId: const PolylineId('direct_route'),
          points: [_partnerPos!, dest],
          color: AppColors.teal,
          width: 4,
          patterns: [PatternItem.dash(12), PatternItem.gap(8)],
        ),
    };

    final etaLabel = _etaMinutes != null && _remainingKm != null
        ? 'ETA $_etaMinutes min · ${_remainingKm!.toStringAsFixed(1)} km to $_destinationTitle'
        : (widget.isPickup
            ? 'Heading to pickup · $_destinationTitle'
            : 'Heading to drop · $_destinationTitle');

    return Container(
      height: widget.height,
      width: double.infinity,
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          children: [
            Positioned.fill(
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _partnerPos ?? dest,
                  zoom: 14.2,
                ),
                style: MapsConfig.carryBoxMapStyle,
                myLocationEnabled: _partnerPos != null,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                myLocationButtonEnabled: false,
                markers: markers,
                polylines: polylines,
                onMapCreated: (ctrl) {
                  _controller = ctrl;
                  Future<void>.delayed(
                    const Duration(milliseconds: 300),
                    _fitCamera,
                  );
                },
              ),
            ),

            // Live ETA / Destination header pill
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.navigation_rounded,
                        color: AppColors.accent,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        etaLabel,
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // External Google Maps Navigation + Focus Live Bike buttons
            Positioned(
              bottom: 12,
              right: 12,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.onOpenExternalMaps != null) ...[
                    Material(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(6),
                      elevation: 2,
                      child: InkWell(
                        onTap: widget.onOpenExternalMaps,
                        borderRadius: BorderRadius.circular(6),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.directions_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Google Maps',
                                style: TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Material(
                    color: AppColors.surface,
                    shape: const CircleBorder(
                      side: BorderSide(color: AppColors.border),
                    ),
                    elevation: 2,
                    shadowColor: AppColors.primary.withValues(alpha: 0.16),
                    child: InkWell(
                      onTap: _focusBike,
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.gps_fixed_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
