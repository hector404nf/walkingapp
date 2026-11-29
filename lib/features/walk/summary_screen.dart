import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/backend.dart';
import '../../core/buttons.dart';
import '../../core/design_icons.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../profile/profile_repository.dart';
import '../steps/steps_repository.dart';
import 'route_map.dart';
import 'walk_controller.dart';
import 'walks_repository.dart';

// ponytail: largo de paso medio, solo para estimar pasos si el sensor no da dato.
const _stepM = 0.75;
// Monedas por caminata: las da el servidor (api.ts, WALK_COINS); aquí solo se muestran.
const _walkCoins = 5;

/// Resumen al terminar (tablero "4 · Resumen y recorrido" del diseño): lee la
/// caminata que quedó en [walkProvider].
// El XP lo da el servidor (api.ts, walkXp); esta fórmula solo lo muestra y debe coincidir.
class SummaryScreen extends ConsumerStatefulWidget {
  const SummaryScreen({super.key});

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryState();
}

class _SummaryState extends ConsumerState<SummaryScreen> {
  // Se calcula y se sube a Neon la primera vez que se arma la pantalla.
  late final Future<(int, SaveResult)> _done = _finish(ref.read(walkProvider));

  /// Pasos reales del sensor para el rango de la caminata; estimados si no hay dato.
  Future<(int, SaveResult)> _finish(WalkState w) async {
    var steps = (w.distanceM / _stepM).round();
    final from = w.startedAt, to = w.endedAt;
    if (from != null && to != null) {
      try {
        steps = await StepsRepository().walkSteps(from, to) ?? steps;
      } catch (_) {
        // se queda la estimación
      }
    }
    final saved = await saveWalk(w, steps);
    if (saved == SaveResult.saved && mounted) ref.invalidate(profileProvider);
    return (steps, saved);
  }

  String? _message(SaveResult? r) => switch (r) {
    SaveResult.saved => 'Guardada en tu historial',
    SaveResult.queued =>
      'Sin conexión: tu caminata está guardada en el teléfono y se subirá sola',
    SaveResult.failed => 'No pudimos guardar esta caminata',
    SaveResult.noAccount =>
      hasBackend ? 'Inicia sesión para guardar tus caminatas' : null,
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(walkProvider);
    final p = ref.watch(profileProvider).value ?? const GameProfile();
    final xp = (s.distanceM / 100).round() + 10;
    final end = s.endedAt ?? DateTime.now();
    final start = s.startedAt ?? end.subtract(s.elapsed);
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<(int, SaveResult)>(
          future: _done,
          builder: (_, snap) {
            final steps = snap.data?.$1 ?? (s.distanceM / _stepM).round();
            final r = snap.data?.$2;
            final msg = _message(r);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        const Text(
                          '¡Gran caminata!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${dayLabel(start)} · ${fmtHm(start)} a ${fmtHm(end)}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: SizedBox(
                            height: 230,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: RouteMap(
                                    points: [
                                      for (final q in s.points) (q.lat, q.lng),
                                    ],
                                  ),
                                ),
                                if (s.points.isNotEmpty)
                                  const Positioned(
                                    left: 12,
                                    bottom: 12,
                                    child: _Legend(),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _Stat('Distancia', fmtKm(s.distanceM)),
                            const SizedBox(width: 10),
                            _Stat('Tiempo', fmtShortClock(s.elapsed)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _Stat('Pasos', fmtInt(steps)),
                            const SizedBox(width: 10),
                            _Stat('Calorías', '${(steps * 0.04).round()} kcal'),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _Rewards(xp: xp, firstWalk: p.walks == 1),
                        if (msg != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              msg,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: r == SaveResult.saved
                                    ? AppColors.primary
                                    : r == SaveResult.failed
                                    ? AppColors.coral
                                    : AppColors.muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlineButtonPill(
                          'Compartir ruta',
                          onTap: () async {
                            // ponytail: copia el resumen al portapapeles; compartir como imagen requiere un plugin.
                            await Clipboard.setData(
                              ClipboardData(
                                text:
                                    'Caminé ${fmtKm(s.distanceM)} en ${fmtShortClock(s.elapsed)} con WalkingApp.',
                              ),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Resumen copiado para compartir',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton(
                          'Listo',
                          height: 52,
                          fontSize: 16,
                          onTap: () => context.go('/home'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Leyenda "Inicio / Fin" sobre el mapa.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LegendDot(AppColors.ring),
        SizedBox(width: 6),
        Text(
          'Inicio',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
        SizedBox(width: 6),
        _LegendDot(AppColors.coral),
        SizedBox(width: 6),
        Text(
          'Fin',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    ),
  );
}

/// "Ganaste en esta caminata": XP, monedas y, si es la primera, una medalla.
class _Rewards extends StatelessWidget {
  const _Rewards({required this.xp, required this.firstWalk});
  final int xp;
  final bool firstWalk;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFF1D6), Color(0xFFFFE6DF)],
      ),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ganaste en esta caminata',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _Prize('+$xp', 'XP', AppColors.primary),
            const SizedBox(width: 10),
            _Prize('+$_walkCoins', 'Monedas', const Color(0xFF7A4B00)),
            if (firstWalk) ...[
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Svg(medalSvg('#FFB547', '#F2674A'), size: 26),
                      const Text(
                        'Primera caminata',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    ),
  );
}

class _Prize extends StatelessWidget {
  const _Prize(this.value, this.label, this.color);
  final String value, label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    ),
  );
}
