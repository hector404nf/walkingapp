import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/reminders.dart';
import '../../core/settings.dart';
import '../profile/profile_repository.dart';
import '../walk/walks_repository.dart';
import 'steps_repository.dart';

enum StepsStatus { loading, ok, needsPermission, unavailable }

class StepsState {
  const StepsState({
    this.status = StepsStatus.loading,
    this.today = 0,
    this.week = 0,
    this.month = 0,
  });
  final StepsStatus status;
  final int today, week, month;
}

class StepsController extends Notifier<StepsState> {
  final _repo = StepsRepository();
  String _day = ''; // día de la última lectura buena

  @override
  StepsState build() {
    if (!_repo.supported) {
      return const StepsState(status: StepsStatus.unavailable);
    }
    final timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
    ref.onDispose(timer.cancel);
    Future.microtask(() => refresh(ask: true));
    return const StepsState();
  }

  /// Reprograma los recordatorios con los pasos de hoy (también al cambiar ajustes).
  Future<void> resync() async {
    try {
      final p = ref.read(profileProvider).value ?? const GameProfile();
      await syncReminders(
        settings: ref.read(settingsProvider),
        today: state.today,
        goal: p.dailyGoal,
        streak: p.streak,
      );
    } catch (_) {
      // sin permiso o sin plugin (pruebas): no es motivo para fallar
    }
  }

  /// Relee los pasos. Con [ask] pide el permiso si todavía no lo hay.
  Future<void> refresh({bool ask = false}) async {
    // Con internet de vuelta, sube las caminatas que quedaron pendientes. Va antes de
    // leer los pasos: Health Connect rechaza lecturas en segundo plano y eso no debe
    // frenar el reenvío.
    unawaited(
      flushPendingWalks()
          .then((n) {
            if (n > 0) {
              ref.invalidate(profileProvider);
              ref.invalidate(walksProvider);
            }
          })
          .catchError((_) {}),
    );
    try {
      if (!await _repo.available()) {
        state = const StepsState(status: StepsStatus.unavailable);
        return;
      }
      var ok = await _repo.hasPermission();
      if (!ok && ask) ok = await _repo.requestPermission();
      if (!ok) {
        state = const StepsState(status: StepsStatus.needsPermission);
        return;
      }
      final s = await _repo.read();
      final day = DateTime.now().toIso8601String().substring(0, 10);
      // Dentro del mismo día los pasos solo suben: una lectura más baja es un
      // dato incompleto de Health Connect y no debe pisar lo ya contado.
      final keep = _day == day && state.status == StepsStatus.ok;
      int up(int old, int now) => keep ? math.max(old, now) : now;
      final today = up(state.today, s.today);
      _day = day;
      // ponytail: si falla la subida se reintenta en el próximo minuto.
      unawaited(
        _repo
            .sync(today)
            .then((goalReached) {
              // Premio nuevo: recarga XP, monedas y racha.
              if (goalReached) ref.invalidate(profileProvider);
            })
            .catchError((_) {}),
      );
      state = StepsState(
        status: StepsStatus.ok,
        today: today,
        week: up(state.week, s.week),
        month: up(state.month, s.month),
      );
      unawaited(resync());
    } catch (_) {
      // Con la app en segundo plano Health Connect rechaza la lectura: se
      // conserva lo último leído y se reintenta en el próximo ciclo.
      if (state.status != StepsStatus.ok) {
        state = const StepsState(status: StepsStatus.unavailable);
      }
    }
  }
}

/// Pasos de los últimos [n] días (del más viejo a hoy) para la gráfica del Historial.
/// Vacío si no hay Health Connect o falta el permiso.
final lastDaysProvider = FutureProvider.autoDispose.family<List<int>, int>((
  ref,
  n,
) async {
  // Se recalcula cuando cambian los pasos de hoy (la lectura de cada minuto).
  ref.watch(stepsProvider.select((s) => s.today));
  final repo = StepsRepository();
  try {
    if (!repo.supported ||
        !await repo.available() ||
        !await repo.hasPermission()) {
      return const [];
    }
    return await repo.lastDays(n);
  } catch (_) {
    return const [];
  }
});

final stepsProvider = NotifierProvider<StepsController, StepsState>(
  StepsController.new,
);
