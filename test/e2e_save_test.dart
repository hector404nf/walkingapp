import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingapp/core/backend.dart';
import 'package:walkingapp/features/profile/profile_repository.dart';
import 'package:walkingapp/features/walk/pending_walks.dart';
import 'package:walkingapp/features/walk/walk_controller.dart';
import 'package:walkingapp/features/walk/walk_session.dart';
import 'package:walkingapp/features/walk/walks_repository.dart';

/// Prueba real contra Neon (usa la cuenta de prueba). Se corre con:
/// flutter test test/e2e_save_test.dart --dart-define-from-file=env.json
void main() {
  test(
    'login -> guardar caminata -> leerla',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      await session.signIn(
        'probe-walkingapp-1@example.com',
        'Probe-Pass-12345',
      );
      expect(signedIn, isTrue);

      final start = DateTime.now().subtract(const Duration(minutes: 5));
      final w = WalkState(
        distanceM: 240,
        elapsed: const Duration(minutes: 4),
        startedAt: start,
        endedAt: DateTime.now(),
        points: [
          TrackPoint(-25.2637, -57.5759, start),
          TrackPoint(-25.2650, -57.5770, start.add(const Duration(minutes: 4))),
        ],
      );

      expect(await saveWalk(w, 320), SaveResult.saved);
      // reenviar la misma caminata no debe fallar ni duplicar
      expect(await saveWalk(w, 320), SaveResult.saved);
      // sin recorrido ni pasos (0 m, 0 pasos): también se guarda
      expect(
        await saveWalk(
          WalkState(startedAt: start.subtract(const Duration(hours: 1))),
          0,
        ),
        SaveResult.saved,
      );

      final container = ProviderContainer();
      // el servidor llevó la cuenta: nombre del token y caminatas guardadas
      final prof = await container.read(profileProvider.future);
      expect(prof.name, 'Probe');
      expect(prof.walks, greaterThanOrEqualTo(2));
      expect(prof.xp, greaterThan(0));
      expect(prof.totalDistanceM, greaterThanOrEqualTo(240));

      final list = await container.read(walksProvider.future);
      // la reenviada no se duplicó (misma hora de inicio = una sola fila)
      expect(
        list.where((x) => x.startedAt.difference(start).inSeconds.abs() < 2),
        hasLength(1),
      );
      // el detalle trae la ruta guardada (2 puntos)
      final mine = list.firstWhere(
        (x) => x.startedAt.difference(start).inSeconds.abs() < 2,
      );
      // y la lista, la ruta adelgazada para la miniatura
      expect(mine.route, hasLength(2));
      final detail = await container.read(walkDetailProvider(mine.id).future);
      expect(detail.route, hasLength(2));
      expect(detail.route.first.$1, closeTo(-25.2637, 1e-6));
      expect(detail.walk.steps, 320);
      // y la de 0 m / 0 pasos quedó guardada
      expect(list.any((x) => x.distanceM == 0 && x.steps == 0), isTrue);
    },
    skip: hasBackend ? false : 'corre con --dart-define-from-file=env.json',
  );

  test(
    'una caminata en cola se sube sola al volver internet, sin duplicarse',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      await session.signIn(
        'probe-walkingapp-1@example.com',
        'Probe-Pass-12345',
      );

      final dir = await Directory.systemTemp.createTemp('e2e_pending');
      addTearDown(() => dir.delete(recursive: true));
      final q = PendingWalks(File('${dir.path}/pending.json'));
      final start = DateTime.now().subtract(const Duration(hours: 3));
      final walk = {
        'started_at': start.toUtc().toIso8601String(),
        'duration_s': 600,
        'distance_m': 700,
        'steps': 900,
        'route': [
          [-25.26, -57.57],
          [-25.261, -57.571],
        ],
      };
      Future<int?> real(Map<String, dynamic> w) async =>
          (await api('POST', '/walks', w))?.statusCode;

      await q.add(walk);
      // sin internet: se queda guardada
      expect(await q.flush((_) async => null), 0);
      expect(await q.all(), hasLength(1));
      // vuelve internet: sube con la API real y sale de la cola
      expect(await q.flush(real), 1);
      expect(await q.all(), isEmpty);
      // si la respuesta se perdió y se reenvía, el servidor no la duplica
      await q.add(walk);
      expect(await q.flush(real), 1);

      final list = await ProviderContainer().read(walksProvider.future);
      expect(
        list.where((x) => x.startedAt.difference(start).inSeconds.abs() < 2),
        hasLength(1),
      );
    },
    skip: hasBackend ? false : 'corre con --dart-define-from-file=env.json',
  );

  test(
    'metas semanal/mensual propias y volver a automática; nombrar y borrar caminata',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      await session.signIn(
        'probe-walkingapp-1@example.com',
        'Probe-Pass-12345',
      );
      Future<GameProfile> me() async => GameProfile.fromJson(
        jsonDecode((await api('GET', '/me'))!.body) as Map<String, dynamic>,
      );
      Future<int?> put(String period, Object? goal) async => (await api(
        'PUT',
        '/goal',
        {'period': period, 'goal': goal},
      ))?.statusCode;

      final daily = (await me()).dailyGoal;
      expect(await put('week', 14000), 200);
      expect(await put('month', 90000), 200);
      var p = await me();
      expect(p.weekGoal, 14000);
      expect(p.monthGoal, 90000);
      // fuera de rango: el servidor lo rechaza
      expect(await put('week', 10), 400);
      expect(await put('daily', null), 400);
      // volver a automática: 7× y 30× la diaria
      expect(await put('week', null), 200);
      expect(await put('month', null), 200);
      p = await me();
      expect(p.weekGoal, daily * 7);
      expect(p.monthGoal, daily * 30);

      // nombrar y borrar una caminata
      final start = DateTime.now().subtract(const Duration(hours: 9));
      final w = WalkState(
        distanceM: 100,
        elapsed: const Duration(minutes: 2),
        startedAt: start,
        endedAt: DateTime.now(),
        points: [
          TrackPoint(-25.2637, -57.5759, start),
          TrackPoint(-25.2650, -57.5770, start.add(const Duration(minutes: 2))),
        ],
      );
      expect(await saveWalk(w, 150), SaveResult.saved);
      Future<WalkRow> mine() async => (await ProviderContainer().read(
        walksProvider.future,
      )).firstWhere((x) => x.startedAt.difference(start).inSeconds.abs() < 2);
      var row = await mine();
      expect(row.name, isNull);
      expect(await renameWalk(row.id, '  Vuelta al parque  '), isTrue);
      row = await mine();
      expect(row.name, 'Vuelta al parque');
      expect(await deleteWalk(row.id), isTrue);
      expect(await deleteWalk(row.id), isFalse); // ya no existe
      final left = await ProviderContainer().read(walksProvider.future);
      expect(left.any((x) => x.id == row.id), isFalse);
    },
    skip: hasBackend ? false : 'corre con --dart-define-from-file=env.json',
  );
}
