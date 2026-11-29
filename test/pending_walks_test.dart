import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:walkingapp/features/walk/pending_walks.dart';

void main() {
  late Directory dir;
  late PendingWalks q;

  Map<String, dynamic> walk(String at) => {
    'started_at': at,
    'duration_s': 60,
    'distance_m': 80,
    'steps': 100,
    'route': [
      [-25.26, -57.57],
    ],
  };

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('pending_walks');
    q = PendingWalks(File('${dir.path}/pending.json'));
  });
  tearDown(() => dir.delete(recursive: true));

  test('lo guardado sobrevive: otra instancia lo lee', () async {
    await q.add(walk('2026-11-13T10:00:00Z'));
    final otra = PendingWalks(File('${dir.path}/pending.json'));
    expect(await otra.all(), hasLength(1));
  });

  test('la misma hora de inicio no se repite en la cola', () async {
    await q.add(walk('2026-11-13T10:00:00Z'));
    await q.add(walk('2026-11-13T10:00:00Z'));
    expect(await q.all(), hasLength(1));
  });

  test('sin red no se pierde nada: todo sigue en la cola', () async {
    await q.add(walk('A'));
    await q.add(walk('B'));
    expect(await q.flush((_) async => null), 0);
    expect(await q.all(), hasLength(2));
  });

  test('las aceptadas salen y las que fallan se quedan', () async {
    await q.add(walk('A'));
    await q.add(walk('B'));
    await q.add(walk('C'));
    final codes = {'A': 201, 'B': 500, 'C': 201};
    final sent = await q.flush((w) async => codes[w['started_at']]);
    expect(sent, 2);
    final left = await q.all();
    expect(left.map((w) => w['started_at']), ['B']);
  });

  test(
    'una caminata inválida (400) se descarta para no reintentar siempre',
    () async {
      await q.add(walk('A'));
      expect(await q.flush((_) async => 400), 0);
      expect(await q.all(), isEmpty);
    },
  );

  test('quitar a un dueño no toca las caminatas de otro', () async {
    await q.add({...walk('A'), 'owner': 'ana@example.com'});
    await q.add({...walk('B'), 'owner': 'beto@example.com'});
    await q.removeOwner('ana@example.com');
    final left = await q.all();
    expect(left.map((w) => w['owner']), ['beto@example.com']);
  });

  test('un archivo dañado se aparta y la cola sigue funcionando', () async {
    await File('${dir.path}/pending.json').writeAsString('{no es json');
    expect(await q.all(), isEmpty);
    expect(File('${dir.path}/pending.json.corrupto').existsSync(), isTrue);
    await q.add(walk('A'));
    expect(await q.all(), hasLength(1));
  });
}
