import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/card.dart';
import '../../core/format.dart';
import '../../core/round_back.dart';
import '../../core/theme.dart';
import '../profile/profile_repository.dart';
import '../steps/steps_controller.dart';
import '../walk/walks_repository.dart';

const _red = Color(0xFFB8321A); // "Meta 10.000" del diseño
const _track = Color(0xFFE3F1EA);
const _barSoft = Color(0xFF9BDCC0);

/// "Mi historial": pasos por día/semana/mes y caminatas recientes.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<HistoryScreen> {
  int _range = 7; // 1 = día, 7 = semana, 30 = mes

  @override
  Widget build(BuildContext context) {
    final walks = ref.watch(walksProvider);
    final days = ref.watch(lastDaysProvider(_range));
    final goal = ref.watch(profileProvider).value?.dailyGoal ?? 10000;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(walksProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              const Row(
                children: [
                  RoundBack(),
                  SizedBox(width: 14),
                  Text(
                    'Mi historial',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _Segments(
                value: _range,
                onChanged: (v) => setState(() => _range = v),
              ),
              const SizedBox(height: 14),
              _StepsCard(
                days: days.value ?? const [],
                loading: days.isLoading,
                goal: goal,
                range: _range,
              ),
              const SizedBox(height: 22),
              const Text(
                'Caminatas recientes',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              ...walks.when(
                loading: () => const [
                  Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                error: (_, _) => const [
                  _Empty(
                    'No pudimos cargar tus caminatas. Desliza para reintentar.',
                  ),
                ],
                data: (list) => list.isEmpty
                    ? const [
                        _Empty(
                          'Aún no hay caminatas. Inicia sesión y graba tu primera ruta.',
                        ),
                      ]
                    : [
                        for (var i = 0; i < list.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: GestureDetector(
                              onTap: () => context.push('/walks/${list[i].id}'),
                              child: _WalkTile(list[i], i),
                            ),
                          ),
                      ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Control Día / Semana / Mes: pastilla blanca sobre fondo menta.
class _Segments extends StatelessWidget {
  const _Segments({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const items = [(1, 'Día'), (7, 'Semana'), (30, 'Mes')];
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _track,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          for (final (v, label) in items)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(v),
                child: Container(
                  alignment: Alignment.center,
                  decoration: v == value
                      ? BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        )
                      : null,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: v == value ? AppColors.primary : AppColors.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.muted,
      ),
    ),
  );
}

/// Total, barras con la meta punteada, promedio y mejor día.
/// [days] va del más viejo a hoy; vacío (sin permiso o sin Health Connect) no se dibuja.
class _StepsCard extends StatelessWidget {
  const _StepsCard({
    required this.days,
    required this.loading,
    required this.goal,
    required this.range,
  });
  final List<int> days;
  final bool loading;
  final int goal, range;

  static const _letters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  static const _barsH = 150.0, _headH = 50.0;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty && !loading) return const SizedBox.shrink();
    final now = DateTime.now();
    DateTime dayOf(int i) => now.subtract(Duration(days: days.length - 1 - i));
    final total = days.fold(0, (a, b) => a + b);
    final best = days.isEmpty ? 0 : days.reduce(math.max);
    final bestIdx = days.isEmpty ? 0 : days.indexOf(best);
    final top = math.max(goal, best) * 1.1;
    final label = range == 1
        ? 'pasos hoy'
        : range == 7
        ? 'pasos esta semana'
        : 'pasos este mes';
    return AppCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  days.isEmpty ? '—' : fmtInt(total),
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: _barsH + _headH + 32,
            child: days.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _GoalLine(goal / top, _barsH, _headH),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: _headH + _barsH * (1 - goal / top) - 28,
                        child: Text(
                          'Meta ${fmtInt(goal)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _red,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        top: _headH,
                        child: Row(
                          children: [
                            for (var i = 0; i < days.length; i++)
                              Expanded(
                                child: _Bar(
                                  fraction: days[i] / top,
                                  color: days[i] == 0
                                      ? _track
                                      : i == days.length - 1
                                      ? AppColors.teal
                                      : days[i] >= goal
                                      ? AppColors.ring
                                      : _barSoft,
                                  letter: days.length <= 7
                                      ? _letters[dayOf(i).weekday - 1]
                                      : (days.length - 1 - i) % 5 == 0
                                      ? '${dayOf(i).day}'
                                      : '',
                                  single: days.length == 1,
                                  narrow: days.length > 14,
                                  steps: days[i],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          if (days.isNotEmpty && range > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Promedio ${fmtInt((total / days.length).round())}',
                    style: _foot,
                  ),
                  Text(
                    range == 7
                        ? 'Mejor día: ${cap(weekdayName(dayOf(bestIdx)))}'
                        : 'Mejor día: ${dayOf(bestIdx).day}',
                    style: _foot,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

const _foot = TextStyle(
  fontSize: 17,
  fontWeight: FontWeight.w700,
  color: AppColors.muted,
);

/// Línea punteada coral de la meta diaria.
class _GoalLine extends CustomPainter {
  _GoalLine(this.fraction, this.barsH, this.headH);
  final double fraction, barsH, headH;

  @override
  void paint(Canvas canvas, Size size) {
    final y = headH + barsH * (1 - fraction).clamp(0.0, 1.0);
    final p = Paint()
      ..color = AppColors.coral
      ..strokeWidth = 2.5;
    for (var x = 4.0; x < size.width - 4; x += 12) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 7, size.width - 4), y),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_GoalLine o) => o.fraction != fraction;
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.fraction,
    required this.color,
    required this.letter,
    required this.single,
    required this.narrow,
    required this.steps,
  });
  final double fraction;
  final Color color;
  final String letter;
  final bool single, narrow;
  final int steps;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${fmtInt(steps)} pasos',
    child: Column(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              // Mínimo visible: un día en cero se ve como una base chiquita.
              heightFactor: fraction.clamp(.08, 1.0),
              widthFactor: single ? .3 : (narrow ? .7 : .66),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(narrow ? 4 : 12),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 24,
          // Con 30 barras la etiqueta es más ancha que la barra: se deja desbordar.
          child: OverflowBox(
            maxWidth: 40,
            child: Text(
              letter,
              softWrap: false,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.muted,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

const _routeColors = [AppColors.coral, AppColors.teal, AppColors.sun];

class _WalkTile extends StatelessWidget {
  const _WalkTile(this.w, this.index);
  final WalkRow w;
  final int index;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(10),
    child: Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: const Color(0xFFE9F3E4),
            borderRadius: BorderRadius.circular(16),
          ),
          child: CustomPaint(
            painter: _RouteThumb(w.route, _routeColors[index % 3]),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                w.name ?? '${dayLabel(w.startedAt)} · ${dayPart(w.startedAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${fmtKm(w.distanceM)} · ${fmtMinutes(Duration(seconds: w.durationS))} · ${fmtInt(w.steps)} pasos',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '+${w.xp} XP',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: AppColors.primary,
          ),
        ),
      ],
    ),
  );
}

/// Dibujo de la ruta ajustado al cuadro, sin mapa: la miniatura del diseño.
class _RouteThumb extends CustomPainter {
  _RouteThumb(this.route, this.color);
  final List<(double, double)> route;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (route.length < 2) return;
    final lats = route.map((p) => p.$1), lngs = route.map((p) => p.$2);
    final minLat = lats.reduce(math.min), maxLat = lats.reduce(math.max);
    final minLng = lngs.reduce(math.min), maxLng = lngs.reduce(math.max);
    // Escala única para no deformar la forma; el eje largo ocupa el cuadro.
    final span = math.max(maxLat - minLat, maxLng - minLng);
    if (span == 0) return;
    const pad = 12.0;
    final scale = (size.width - pad * 2) / span;
    final dx = (size.width - (maxLng - minLng) * scale) / 2;
    final dy = (size.height - (maxLat - minLat) * scale) / 2;
    final path = Path();
    for (var i = 0; i < route.length; i++) {
      final x = dx + (route[i].$2 - minLng) * scale;
      final y = dy + (maxLat - route[i].$1) * scale; // el norte va arriba
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_RouteThumb o) => o.route != route || o.color != color;
}
