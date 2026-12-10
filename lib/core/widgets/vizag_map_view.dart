import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../features/delivery/data/models/delivery_models.dart';
import '../config/maps_config.dart';
import '../services/partner_location_service.dart';
import '../theme/app_colors.dart';

/// Real-time interactive Google Map for Lunch Box Vizag Delivery Partner Dashboard.
/// Renders live GPS marker and real admin-configured demand zones from the API.
class VizagMapView extends StatefulWidget {
  const VizagMapView({
    super.key,
    required this.isOnline,
    this.demandZones = const [],
    this.zoneName = '',
  });

  final bool isOnline;
  final List<DemandZone> demandZones;
  final String zoneName;

  @override
  State<VizagMapView> createState() => _VizagMapViewState();
}

class _VizagMapViewState extends State<VizagMapView> {
  GoogleMapController? _mapController;
  StreamSubscription<PartnerLiveNavUpdate>? _navSub;
  LatLng _partnerPos = MapsConfig.vizagCenter;
  bool _gpsActive = false;

  BitmapDescriptor? _onlineBikeIcon;
  BitmapDescriptor? _offlineBikeIcon;

  @override
  void initState() {
    super.initState();
    final cached = PartnerLocationService.instance.lastPosition;
    if (cached != null) {
      _partnerPos = cached;
      _gpsActive = true;
    }
    _loadMarkers();
    _initLiveLocation();
    _navSub = PartnerLocationService.instance.navStream.listen((update) {
      if (!mounted) return;
      setState(() {
        _partnerPos = update.position;
        _gpsActive = true;
      });
    });
  }

  @override
  void dispose() {
    _navSub?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadMarkers() async {
    final onlineIcon = await MapsConfig.createPinMarker(
      fillColor: AppColors.primary,
      icon: Icons.two_wheeler_rounded,
      size: 106,
      showPulseRing: true,
    );
    final offlineIcon = await MapsConfig.createPinMarker(
      fillColor: AppColors.textMuted,
      icon: Icons.two_wheeler_rounded,
      size: 96,
    );
    if (!mounted) return;
    setState(() {
      _onlineBikeIcon = onlineIcon;
      _offlineBikeIcon = offlineIcon;
    });
  }

  Future<void> _initLiveLocation() async {
    final pos = await PartnerLocationService.instance.getCurrentPosition();
    if (pos == null || !mounted) return;
    setState(() {
      _partnerPos = pos;
      _gpsActive = true;
    });
    await _recenter();
  }

  Future<void> _recenter() async {
    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(_partnerPos, 14.3),
    );
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('partner_self'),
        position: _partnerPos,
        icon: (widget.isOnline ? _onlineBikeIcon : _offlineBikeIcon) ??
            BitmapDescriptor.defaultMarkerWithHue(
              widget.isOnline
                  ? BitmapDescriptor.hueGreen
                  : BitmapDescriptor.hueOrange,
            ),
        anchor: const Offset(0.5, 0.5),
        infoWindow: InfoWindow(
          title: widget.isOnline ? 'You are On Duty' : 'You are Off Duty',
          snippet: 'Lunch Box Vizag Partner · Live GPS',
        ),
      ),
    };

    // Real demand zones returned by GET /partner/dashboard
    final circles = <Circle>{
      if (widget.isOnline)
        for (var i = 0; i < widget.demandZones.length; i++)
          Circle(
            circleId: CircleId('zone_${widget.demandZones[i].id}'),
            center: widget.demandZones[i].center,
            radius: widget.demandZones[i].radiusMeters,
            fillColor: (i.isEven ? AppColors.primary : AppColors.accent)
                .withValues(alpha: 0.14),
            strokeColor: (i.isEven ? AppColors.primary : AppColors.accent)
                .withValues(alpha: 0.50),
            strokeWidth: 2,
          ),
    };

    final pillText = widget.isOnline
        ? (widget.demandZones.isNotEmpty
            ? '${widget.demandZones.length} Active Demand ${widget.demandZones.length == 1 ? 'Zone' : 'Zones'}'
            : (widget.zoneName.isNotEmpty
                ? 'On Duty · ${widget.zoneName}'
                : 'On Duty · Live GPS'))
        : 'Go On Duty to receive assignments';

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: _partnerPos,
            zoom: 13.8,
          ),
          style: MapsConfig.carryBoxMapStyle,
          myLocationEnabled: _gpsActive,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
          compassEnabled: false,
          markers: markers,
          circles: circles,
          padding: const EdgeInsets.only(top: 108, bottom: 320),
          onMapCreated: (ctrl) => _mapController = ctrl,
        ),

        // Floating Zone Status Pill & Recenter Button
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 58, 12, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: widget.isOnline
                          ? AppColors.primary.withValues(alpha: 0.25)
                          : AppColors.border,
                    ),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.isOnline
                            ? Icons.bolt_rounded
                            : Icons.pause_circle_outline_rounded,
                        size: 14,
                        color: widget.isOnline
                            ? AppColors.accent
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        pillText,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
                Material(
                  color: AppColors.surface.withValues(alpha: 0.96),
                  shape: const CircleBorder(
                    side: BorderSide(color: AppColors.border),
                  ),
                  elevation: 2,
                  shadowColor: AppColors.primary.withValues(alpha: 0.14),
                  child: InkWell(
                    onTap: _recenter,
                    customBorder: const CircleBorder(),
                    child: const SizedBox(
                      width: 38,
                      height: 38,
                      child: Icon(
                        Icons.my_location_rounded,
                        color: AppColors.primary,
                        size: 19,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
