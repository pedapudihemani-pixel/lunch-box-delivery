import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_colors.dart';

class MapsConfig {
  MapsConfig._();

  /// Default camera center (Visakhapatnam) used only before live GPS is acquired.
  static const LatLng vizagCenter = LatLng(17.7413, 83.3338);

  static double distanceKm(LatLng a, LatLng b) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(b.latitude - a.latitude);
    final dLng = _degToRad(b.longitude - a.longitude);
    final sinLat = math.sin(dLat / 2);
    final sinLng = math.sin(dLng / 2);
    final h = sinLat * sinLat +
        math.cos(_degToRad(a.latitude)) *
            math.cos(_degToRad(b.latitude)) *
            sinLng *
            sinLng;
    return 2 * earthRadiusKm * math.asin(math.sqrt(h.clamp(0.0, 1.0)));
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  static LatLngBounds boundsFromPoints(List<LatLng> points) {
    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    if ((maxLat - minLat).abs() < 0.0005) {
      minLat -= 0.002;
      maxLat += 0.002;
    }
    if ((maxLng - minLng).abs() < 0.0005) {
      minLng -= 0.002;
      maxLng += 0.002;
    }
    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  static Future<BitmapDescriptor> createPinMarker({
    required Color fillColor,
    required IconData icon,
    Color iconColor = Colors.white,
    double size = 96,
    bool showPulseRing = false,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final center = Offset(size / 2, size / 2);

    if (showPulseRing) {
      canvas.drawCircle(
        center,
        size * 0.48,
        Paint()..color = fillColor.withValues(alpha: 0.22),
      );
    }

    canvas.drawCircle(
      center.translate(0, 3),
      size * 0.34,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    canvas.drawCircle(center, size * 0.36, Paint()..color = Colors.white);
    canvas.drawCircle(center, size * 0.30, Paint()..color = fillColor);

    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    textPainter.text = TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontSize: size * 0.32,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        color: iconColor,
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - textPainter.height / 2,
      ),
    );

    final image = await recorder
        .endRecording()
        .toImage(size.toInt(), size.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData?.buffer.asUint8List() ?? Uint8List(0);
    return BitmapDescriptor.bytes(bytes, width: size / 2.2, height: size / 2.2);
  }

  static const String carryBoxMapStyle = '''
[
  {"elementType": "geometry", "stylers": [{"color": "#f6f9f9"}]},
  {"elementType": "labels.text.fill", "stylers": [{"color": "#473752"}]},
  {"elementType": "labels.text.stroke", "stylers": [{"color": "#ffffff"}]},
  {"featureType": "poi.park", "elementType": "geometry", "stylers": [{"color": "#dcecd9"}]},
  {"featureType": "poi.business", "stylers": [{"visibility": "off"}]},
  {"featureType": "road", "elementType": "geometry", "stylers": [{"color": "#ffffff"}]},
  {"featureType": "road.arterial", "elementType": "geometry", "stylers": [{"color": "#fbf6e5"}]},
  {"featureType": "road.highway", "elementType": "geometry", "stylers": [{"color": "#f4e6b8"}]},
  {"featureType": "road.highway", "elementType": "geometry.stroke", "stylers": [{"color": "#cfaf3b"}]},
  {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#bfe0e4"}]},
  {"featureType": "water", "elementType": "labels.text.fill", "stylers": [{"color": "#377b83"}]}
]
''';

  static Color get brandPrimary => AppColors.primary;
}
