import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Caminatas que no se pudieron subir (sin internet): se guardan en el teléfono y
/// se reenvían solas. Reenviar es seguro: el servidor ignora duplicados por
/// `started_at`, así que un reintento no repite la caminata ni su XP.
class PendingWalks {
  PendingWalks(this._file);
  final File _file;

  static PendingWalks? _shared;

  /// La cola de la app, en su carpeta privada.
  static Future<PendingWalks> open() async => _shared ??= PendingWalks(
    File('${(await getApplicationSupportDirectory()).path}/pending_walks.json'),
  );

  Future<List<Map<String, dynamic>>> all() async {
    if (!await _file.exists()) return [];
    try {
      return [
        for (final w in jsonDecode(await _file.readAsString()) as List)
          w as Map<String, dynamic>,
      ];
    } catch (_) {
      // Archivo dañado: se aparta (no se borra) para no perder lo que haya dentro.
      await _file.rename('${_file.path}.corrupto').catchError((_) => _file);
      return [];
    }
  }

  /// Guarda en un archivo temporal y lo renombra: si se corta a la mitad no queda roto.
  Future<void> _save(List<Map<String, dynamic>> list) async {
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(jsonEncode(list), flush: true);
    await tmp.rename(_file.path);
  }

  /// Agrega una caminata; si ya estaba (misma hora de inicio) la reemplaza.
  Future<void> add(Map<String, dynamic> walk) async {
    final list = await all()
      ..removeWhere((w) => w['started_at'] == walk['started_at']);
    await _save([...list, walk]);
  }

  /// Quita de la cola las caminatas de [owner] (p. ej. al borrar su cuenta).
  Future<void> removeOwner(String owner) async {
    final list = await all();
    final keep = [
      for (final w in list)
        if (w['owner'] != owner) w,
    ];
    if (keep.length != list.length) await _save(keep);
  }

  /// Reenvía las pendientes con [send], que devuelve el código HTTP o null si no hubo
  /// red. Quita las aceptadas (201) y las que el servidor rechaza por inválidas (400,
  /// reintentar no las arregla). El resto se queda para otra vez. Devuelve cuántas subieron.
  // ponytail: una caminata inválida (400) se descarta sin avisar; guardarla aparte si pasa seguido.
  Future<int> flush(
    Future<int?> Function(Map<String, dynamic> walk) send,
  ) async {
    final list = await all();
    if (list.isEmpty) return 0;
    final keep = <Map<String, dynamic>>[];
    var sent = 0;
    for (final w in list) {
      final code = await send(w);
      if (code == 201) {
        sent++;
      } else if (code != 400) {
        keep.add(w);
      }
    }
    if (keep.length != list.length) await _save(keep);
    return sent;
  }
}
