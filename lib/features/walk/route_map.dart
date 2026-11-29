import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/map_style.dart';
import '../../core/theme.dart';

/// Mapa con la ruta como en el diseño: línea coral con borde blanco, círculo verde
/// al inicio y coral al final. Se encuadra solo para que se vea toda la ruta.
class RouteMap extends StatefulWidget {
  const RouteMap({super.key, required this.points, this.interactive = false});

  /// Puntos de la ruta (lat, lng), del inicio al final.
  final List<(double, double)> points;

  /// false: no se mueve con el dedo (tarjetas de resumen).
  final bool interactive;

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  BitmapDescriptor? _start, _end;

  @override
  void initState() {
    super.initState();
    unawaited(_loadMarkers());
  }

  /// Círculo de color con borde blanco, igual al marcador del diseño.
  Future<BitmapDescriptor> _dot(Color color) async {
    const px = 72.0; // se pide con ratio 3: 24 px lógicos
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.drawCircle(
      const Offset(px / 2, px / 2),
      px / 2,
      Paint()..color = Colors.white,
    );
    c.drawCircle(
      const Offset(px / 2, px / 2),
      px / 2 - 12,
      Paint()..color = color,
    );
    final img = await rec.endRecording().toImage(px.toInt(), px.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(
      data!.buffer.asUint8List(),
      imagePixelRatio: 3,
    );
  }

  Future<void> _loadMarkers() async {
    if (kIsWeb) return;
    try {
      final s = await _dot(AppColors.ring), e = await _dot(AppColors.coral);
      if (mounted) {
        setState(() {
          _start = s;
          _end = e;
        });
      }
    } catch (_) {
      // sin marcadores propios se usan los de Google
    }
  }

  void _fit(GoogleMapController c, List<LatLng> pts) {
    if (pts.length < 2) return;
    final lats = pts.map((p) => p.latitude), lngs = pts.map((p) => p.longitude);
    double lo(Iterable<double> v) => v.reduce((a, b) => a < b ? a : b);
    double hi(Iterable<double> v) => v.reduce((a, b) => a > b ? a : b);
    final bounds = LatLngBounds(
      southwest: LatLng(lo(lats), lo(lngs)),
      northeast: LatLng(hi(lats), hi(lngs)),
    );
    // El mapa necesita un instante para tener tamaño antes de encuadrar.
    Future.delayed(const Duration(milliseconds: 300), () {
      c.moveCamera(CameraUpdate.newLatLngBounds(bounds, 48)).catchError((_) {});
    });
  }

  @override
  Widget build(BuildContext context) {
    // ponytail: el mapa de Google en web necesita otra clave; se ve en el teléfono.
    if (kIsWeb || widget.points.isEmpty) {
      return ColoredBox(
        color: const Color(0xFFE9F3E4),
        child: Center(
          child: Text(
            kIsWeb
                ? 'El mapa se ve en el teléfono'
                : 'Esta caminata no tiene ruta',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.muted,
            ),
          ),
        ),
      );
    }
    final pts = [for (final (lat, lng) in widget.points) LatLng(lat, lng)];
    final gestures = widget.interactive;
    return GoogleMap(
      style: mapStyleJson,
      initialCameraPosition: CameraPosition(target: pts.first, zoom: 17),
      onMapCreated: (c) => _fit(c, pts),
      polylines: {
        // Borde blanco por debajo y la línea coral por encima, como en el diseño.
        Polyline(
          polylineId: const PolylineId('casing'),
          points: pts,
          color: Colors.white,
          width: 13,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
        ),
        Polyline(
          polylineId: const PolylineId('route'),
          points: pts,
          color: AppColors.coral,
          width: 7,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
        ),
      },
      markers: {
        Marker(
          markerId: const MarkerId('start'),
          position: pts.first,
          anchor: const Offset(.5, .5),
          icon:
              _start ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        ),
        if (pts.length > 1)
          Marker(
            markerId: const MarkerId('end'),
            position: pts.last,
            anchor: const Offset(.5, .5),
            icon:
                _end ??
                BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          ),
      },
      scrollGesturesEnabled: gestures,
      zoomGesturesEnabled: gestures,
      rotateGesturesEnabled: gestures,
      tiltGesturesEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
    );
  }
}
