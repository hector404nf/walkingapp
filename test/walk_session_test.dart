import 'package:flutter_test/flutter_test.dart';
import 'package:walkingapp/features/walk/walk_session.dart';

void main() {
  final t0 = DateTime(2026, 11, 12, 8);
  TrackPoint p(double lat, int sec, {double acc = 5}) =>
      TrackPoint(lat, -57.0, t0.add(Duration(seconds: sec)), accuracy: acc);

  test('suma distancia (0,001° de latitud ≈ 111 m)', () {
    final s = WalkSession();
    expect(s.add(p(-25.000, 0)), isTrue);
    expect(s.add(p(-25.001, 60)), isTrue);
    expect(s.distanceM, closeTo(111.2, 1.5));
  });

  test('descarta puntos con mala precisión', () {
    final s = WalkSession();
    expect(s.add(p(-25.000, 0, acc: 40)), isFalse);
    expect(s.points, isEmpty);
    expect(s.distanceM, 0);
  });

  test('descarta precisión peor que 20 m', () {
    expect(WalkSession().add(p(-25.0, 0, acc: 21)), isFalse);
    expect(WalkSession().add(p(-25.0, 0, acc: 20)), isTrue);
  });

  test('GPS quieto que "tiembla" no suma distancia', () {
    final s = WalkSession();
    s.add(p(-25.0000, 0));
    // ≈ 8 m de deriva cada 30 s estando parado: 0,27 m/s
    for (var i = 1; i <= 20; i++) {
      s.add(p(-25.0000 + (i.isEven ? 0.00007 : 0), i * 30));
    }
    expect(s.distanceM, 0);
    expect(s.points.length, 1);
  });

  test('caminar normal (1,4 m/s) sí suma', () {
    final s = WalkSession();
    s.add(p(-25.0000, 0));
    for (var i = 1; i <= 10; i++) {
      s.add(p(-25.0 - i * 0.0000126 * 5, i * 5)); // ≈ 7 m cada 5 s
    }
    expect(s.distanceM, closeTo(70, 3));
  });

  test('descarta saltos imposibles de GPS', () {
    final s = WalkSession();
    s.add(p(-25.00, 0));
    expect(s.add(p(-25.01, 10)), isFalse); // 1,1 km en 10 s
    expect(s.distanceM, 0);
  });

  test('ritmo y reloj', () {
    expect(fmtPace(const Duration(seconds: 600), 1000), "10'00\"");
    expect(fmtPace(Duration.zero, 0), "--'--\"");
    expect(fmtClock(const Duration(minutes: 42, seconds: 15)), '00:42:15');
  });
}
