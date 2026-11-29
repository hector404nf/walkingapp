import 'format.dart';
import 'settings.dart';

/// Frases de Pipo según el tono elegido. Se escoge una por día (no cambia cada
/// vez que se redibuja la pantalla). El tono agresivo es humor opcional: se
/// burla de lo que hiciste (o no), nunca de cómo eres.
enum PipoMood { ready, behind, done, streakRisk }

String pipoLine(
  PipoTone tone,
  PipoMood mood, {
  int left = 0,
  int streak = 0,
  DateTime? day,
}) {
  final d = day ?? DateTime.now();
  final seed = d.year * 400 + d.month * 31 + d.day;
  final n = fmtInt(left);
  final pool = switch ((tone, mood)) {
    (PipoTone.kind, PipoMood.ready) => [
      '¡Toca play cuando quieras empezar!',
      'Un paso a la vez, yo te acompaño.',
    ],
    (PipoTone.kind, PipoMood.behind) => [
      '¡A $n pasos de tu meta diaria!',
      'Te faltan $n pasos, ¡tú puedes!',
    ],
    (PipoTone.kind, PipoMood.done) => [
      '¡Meta diaria cumplida, sigue así!',
      '¡Lo lograste hoy! Estoy orgulloso.',
    ],
    (PipoTone.kind, PipoMood.streakRisk) => [
      'Tu racha de $streak días te espera: ¡aún estás a tiempo!',
    ],
    (PipoTone.spicy, PipoMood.ready) => [
      '¿Vas a empezar o seguimos mirando el celular?',
      'Las piernas no se mueven solas, ¿sabías?',
    ],
    (PipoTone.spicy, PipoMood.behind) => [
      'Aún te faltan $n pasos. ¿Sofá otra vez?',
      '$n pasos pendientes. No se caminan solos.',
    ],
    (PipoTone.spicy, PipoMood.done) => [
      'Meta cumplida. Sorprendente, la verdad.',
      'Mira vos, sí podías.',
    ],
    (PipoTone.spicy, PipoMood.streakRisk) => [
      'Tu racha de $streak días se va a la basura si no te mueves.',
    ],
    (PipoTone.savage, PipoMood.ready) => [
      'Dale, fracasado, ¿cuándo empiezas?',
      '¿Otro día de excusas o vas a caminar de una vez?',
    ],
    (PipoTone.savage, PipoMood.behind) => [
      'Te faltan $n pasos, fracasado. Levanta ese cuerpo.',
      '$n pasos y sigues sentado. Patético.',
    ],
    (PipoTone.savage, PipoMood.done) => [
      'Cumpliste la meta. Por una vez no me diste vergüenza.',
      'Meta lista. No te lo creas, mañana otra vez.',
    ],
    (PipoTone.savage, PipoMood.streakRisk) => [
      'Vas a tirar $streak días de racha por pereza, fracasado.',
    ],
  };
  return pool[seed % pool.length];
}
