import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:health/health.dart';

import '../../core/backend.dart';

class StepsSnapshot {
  const StepsSnapshot({
    required this.today,
    required this.week,
    required this.month,
  });
  final int today, week, month;
}

/// Lee los pasos desde Health Connect (Android) / HealthKit (iOS): el teléfono
/// los cuenta solo todo el día, sin necesidad de iniciar una caminata.
class StepsRepository {
  final _health = Health();
  bool _configured = false;
  static const _types = [HealthDataType.STEPS];

  /// En web no hay sensores de salud.
  bool get supported => !kIsWeb;

  /// false si el teléfono no tiene Health Connect instalado.
  Future<bool> available() async {
    if (!_configured) {
      await _health.configure();
      _configured = true;
    }
    return _health.isHealthConnectAvailable();
  }

  Future<bool> hasPermission() async =>
      await _health.hasPermissions(_types) ?? false;

  Future<bool> requestPermission() => _health.requestAuthorization(_types);

  /// Pasos de cada uno de los últimos [n] días, del más viejo a hoy.
  Future<List<int>> lastDays(int n) async {
    final now = DateTime.now();
    final out = <int>[];
    for (var i = n - 1; i >= 0; i--) {
      final from = DateTime(now.year, now.month, now.day - i);
      final to = i == 0 ? now : DateTime(now.year, now.month, now.day - i + 1);
      out.add(await _health.getTotalStepsInInterval(from, to) ?? 0);
    }
    return out;
  }

  /// Pasos reales del sensor del teléfono entre [from] y [to]; null si no hay dato.
  // ponytail: Health Connect puede tardar en sincronizar y devolver 0 para una
  // caminata recién terminada; el llamador cae a la estimación por distancia.
  Future<int?> walkSteps(DateTime from, DateTime to) async {
    if (!supported || !await available() || !await hasPermission()) return null;
    final n = await _health.getTotalStepsInInterval(from, to);
    return (n == null || n == 0) ? null : n;
  }

  /// Guarda los pasos de hoy en Neon (si hay cuenta iniciada).
  /// Devuelve true si con esto el servidor dio un premio de meta (día, semana o mes).
  Future<bool> sync(int today) async {
    if (!signedIn) return false;
    final n = DateTime.now();
    final day =
        '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
    final r = await api('PUT', '/steps', {'day': day, 'steps': today});
    if (r == null || r.statusCode != 200) return false;
    // Día, semana o mes: cualquier premio nuevo hace que se recargue el perfil.
    final m = jsonDecode(r.body) as Map;
    return m['goalReached'] == true ||
        m['weekReached'] == true ||
        m['monthReached'] == true;
  }

  Future<StepsSnapshot> read() async {
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    // Semana desde el lunes; el constructor normaliza días negativos.
    final weekStart = DateTime(
      now.year,
      now.month,
      now.day - (now.weekday - 1),
    );
    final monthStart = DateTime(now.year, now.month);
    Future<int> sum(DateTime from) async =>
        await _health.getTotalStepsInInterval(from, now) ?? 0;
    return StepsSnapshot(
      today: await sum(dayStart),
      week: await sum(weekStart),
      month: await sum(monthStart),
    );
  }
}
