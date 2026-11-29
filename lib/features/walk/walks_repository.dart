import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend.dart';
import 'pending_walks.dart';
import 'walk_controller.dart';

/// queued: no se pudo subir ahora (sin internet) y quedó guardada en el teléfono
/// para subirse sola. failed: el servidor la rechazó y no hay nada que reintentar.
enum SaveResult { saved, queued, noAccount, failed }

/// Un POST a /walks. Devuelve el código HTTP, o null si no hubo red o sesión.
/// El campo `owner` es solo de la cola local: no viaja al servidor.
Future<int?> _postWalk(Map<String, dynamic> walk) async {
  try {
    final body = {...walk}..remove('owner');
    return (await api('POST', '/walks', body))?.statusCode;
  } catch (_) {
    return null;
  }
}

/// Reenvío desde la cola: una caminata de otra cuenta no se sube a esta; se queda
/// esperando a que su dueño vuelva a entrar.
Future<int?> _postQueued(Map<String, dynamic> walk) async {
  final owner = walk['owner'];
  if (owner != null && owner != session.email) return null;
  return _postWalk(walk);
}

/// Olvida las caminatas pendientes de [email] (al borrar su cuenta).
Future<void> forgetPendingWalks(String email) async {
  try {
    await (await PendingWalks.open()).removeOwner(email.toLowerCase());
  } catch (_) {
    // sin cola no hay nada que olvidar
  }
}

/// Sube la caminata terminada a Neon (función api, tabla walks). Si no hay
/// conexión, la guarda en el teléfono y se reenvía sola (ver [flushPendingWalks]).
Future<SaveResult> saveWalk(WalkState w, int steps) async {
  // Toda caminata terminada se guarda, aunque tenga 0 pasos; solo falta la cuenta.
  if (!signedIn) return SaveResult.noAccount;
  final walk = {
    'started_at': (w.startedAt ?? DateTime.now().subtract(w.elapsed))
        .toUtc()
        .toIso8601String(),
    'duration_s': w.elapsed.inSeconds,
    'distance_m': w.distanceM.round(),
    'steps': steps,
    'route': [
      for (final p in w.points) [p.lat, p.lng],
    ],
  };
  final code = await _postWalk(walk);
  if (code == 201) return SaveResult.saved;
  // 400: el servidor la rechaza por inválida; reintentar no la arregla.
  if (code == 400) return SaveResult.failed;
  // Sin red, sin sesión vigente o error del servidor: no se pierde, se guarda para después.
  try {
    // Se anota de quién es: si otra persona entra después, no se sube a su cuenta.
    await (await PendingWalks.open()).add({...walk, 'owner': session.email});
    return SaveResult.queued;
  } catch (_) {
    return SaveResult.failed; // ni siquiera se pudo escribir en el teléfono
  }
}

/// Reenvía las caminatas que quedaron pendientes. Devuelve cuántas subieron.
Future<int> flushPendingWalks() async {
  if (!signedIn) return 0;
  try {
    return await (await PendingWalks.open()).flush(_postQueued);
  } catch (_) {
    return 0;
  }
}

class WalkRow {
  const WalkRow(
    this.id,
    this.startedAt,
    this.durationS,
    this.distanceM,
    this.steps, [
    this.route = const [],
    this.name,
  ]);

  factory WalkRow.fromJson(Map<String, dynamic> w) => WalkRow(
    w['id'] as String,
    DateTime.parse(w['started_at'] as String).toLocal(),
    w['duration_s'] as int,
    w['distance_m'] as int,
    w['steps'] as int,
    [
      for (final p in (w['route'] as List? ?? const []))
        ((p[0] as num).toDouble(), (p[1] as num).toDouble()),
    ],
    w['name'] as String?,
  );

  /// Nombre que le puso la persona (null si no tiene).
  final String? name;

  final String id;
  final DateTime startedAt;
  final int durationS, distanceM, steps;

  /// Ruta (lat, lng). En la lista viene adelgazada (~30 puntos), solo para miniaturas.
  final List<(double, double)> route;

  /// XP que dio la caminata; misma fórmula que el servidor (`walkXp` en api.ts).
  int get xp => (distanceM / 100).round() + 10;
}

/// Una caminata con su ruta como pares (lat, lng).
class WalkDetail {
  const WalkDetail(this.walk, this.route);
  final WalkRow walk;
  final List<(double, double)> route;
}

final walkDetailProvider = FutureProvider.autoDispose
    .family<WalkDetail, String>((ref, id) async {
      final r = await api('GET', '/walks/$id');
      if (r == null || r.statusCode != 200) {
        throw Exception('walk ${r?.statusCode}');
      }
      final w = jsonDecode(r.body) as Map<String, dynamic>;
      return WalkDetail(WalkRow.fromJson(w), [
        for (final p in w['route'] as List)
          ((p[0] as num).toDouble(), (p[1] as num).toDouble()),
      ]);
    });

/// Borra una caminata (los puntos ya ganados se quedan). true si se borró.
Future<bool> deleteWalk(String id) async {
  try {
    final r = await api('DELETE', '/walks/$id');
    return r?.statusCode == 200;
  } catch (_) {
    return false;
  }
}

/// Le pone nombre a una caminata; vacío lo quita. true si se guardó.
Future<bool> renameWalk(String id, String name) async {
  try {
    final r = await api('PUT', '/walks/$id', {'name': name});
    return r?.statusCode == 200;
  } catch (_) {
    return false;
  }
}

/// Últimas caminatas del usuario (vacío sin cuenta).
final walksProvider = FutureProvider.autoDispose<List<WalkRow>>((ref) async {
  if (!signedIn) return const [];
  final r = await api('GET', '/walks');
  if (r == null || r.statusCode != 200) {
    throw Exception('walks ${r?.statusCode}');
  }
  return [
    for (final w in jsonDecode(r.body) as List)
      WalkRow.fromJson(w as Map<String, dynamic>),
  ];
});
