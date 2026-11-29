import 'dart:math' as math;

class TrackPoint {
  const TrackPoint(this.lat, this.lng, this.time, {this.accuracy = 0});
  final double lat, lng, accuracy;
  final DateTime time;
}

/// Distancia en metros entre dos puntos (fórmula de haversine).
double haversineMeters(TrackPoint a, TrackPoint b) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(b.lat - a.lat);
  final dLng = rad(b.lng - a.lng);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.lat)) *
          math.cos(rad(b.lat)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(h));
}

/// Acumula la ruta de una caminata descartando lecturas GPS poco fiables.
class WalkSession {
  // 20 m es el corte habitual de las apps de rutas; peor que eso, el punto no sirve.
  static const maxAccuracyM = 20.0;
  static const maxSpeedMs = 12.0; // > 43 km/h no es una caminata: salto de GPS
  // ponytail: parado, el GPS "camina" solo (5-20 m); bajo 0,5 m/s se ignora el
  // punto. Ceiling: no cuenta caminar muy despacio; afinar con filtro de Kalman.
  static const minSpeedMs = 0.5;

  final points = <TrackPoint>[];
  double distanceM = 0;

  /// Devuelve true si el punto se aceptó.
  bool add(TrackPoint p) {
    if (p.accuracy > maxAccuracyM) return false;
    if (points.isNotEmpty) {
      final last = points.last;
      final dt = p.time.difference(last.time).inMilliseconds / 1000;
      if (dt <= 0) return false;
      final d = haversineMeters(last, p);
      final v = d / dt;
      if (v > maxSpeedMs || v < minSpeedMs) return false;
      distanceM += d;
    }
    points.add(p);
    return true;
  }
}

/// 42:15 -> "00:42:15"
String fmtClock(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

/// Ritmo en min/km, ej. 13'05". Sin distancia suficiente devuelve guiones.
String fmtPace(Duration elapsed, double distanceM) {
  if (distanceM < 10) return "--'--\"";
  final s = (elapsed.inSeconds / (distanceM / 1000)).round();
  return "${s ~/ 60}'${(s % 60).toString().padLeft(2, '0')}\"";
}
