import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/card.dart';
import '../../core/design_icons.dart';
import '../../core/format.dart';
import '../../core/progress_ring.dart';
import '../../core/theme.dart';
import '../profile/celebrate.dart';
import '../profile/my_pipo.dart';
import '../profile/profile_repository.dart';
import '../steps/steps_controller.dart';
import '../walk/walk_controller.dart';

/// Inicio (tablero "2 · Inicio" del diseño).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(stepsProvider);
    // Aviso al ganar XP o monedas y festejo al subir de nivel.
    ref.listen<AsyncValue<GameProfile>>(profileProvider, (_, next) {
      if (next.hasValue) celebrateChanges(context, next.requireValue);
    });
    // Mientras carga (o sin cuenta) se muestra el perfil vacío.
    final p = ref.watch(profileProvider).value ?? const GameProfile();
    final steps = st.today;
    final goal = p.dailyGoal;
    // ponytail: distancia, kcal y minutos activos estimados desde los pasos; usar datos reales de Health Connect después.
    final kcal = (steps * 0.04).round();
    final activeMin = steps ~/ 100;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          children: [
            _Header(p),
            const SizedBox(height: 14),
            if (st.status == StepsStatus.needsPermission ||
                st.status == StepsStatus.unavailable) ...[
              _StepsNotice(st.status),
              const SizedBox(height: 14),
            ],
            AppCard(
              radius: 28,
              shadow: CardShadow.hero,
              padding: EdgeInsets.zero,
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                    child: Column(
                      children: [
                        ProgressRing(
                          progress: steps / goal,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                fmtInt(steps),
                                style: const TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  height: 1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'de ${fmtInt(goal)} pasos',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.muted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _Pill(
                                steps >= goal
                                    ? '¡Meta cumplida!'
                                    : '¡Faltan ${fmtInt(goal - steps)}!',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _Stat(
                              fmtKm(steps * 0.75, decimals: 1),
                              'Distancia',
                            ),
                            const SizedBox(width: 8),
                            _Stat('$kcal', 'Kcal'),
                            const SizedBox(width: 8),
                            _Stat(
                              '${activeMin ~/ 60}h ${activeMin % 60}m',
                              'Activo',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Positioned(right: 14, top: 12, child: MyPipo(size: 52)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _Streak(p),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                children: [
                  _GoalBar(
                    'Meta semanal',
                    '${fmtInt(st.week)} / ${fmtInt(p.weekGoal)}',
                    st.week / p.weekGoal,
                    AppColors.teal,
                  ),
                  const SizedBox(height: 10),
                  _GoalBar(
                    'Meta mensual',
                    '${fmtInt(st.month)} / ${fmtInt(p.monthGoal)}',
                    st.month / p.monthGoal,
                    AppColors.sun,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _StartButton(
              onTap: () {
                // Empieza a grabar y abre el mapa (como "Empezar caminata" del diseño).
                unawaited(ref.read(walkProvider.notifier).start());
                context.push('/walk');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(999),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: .3),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Material(
      color: AppColors.primary,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: const SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Svg(iconPlay, size: 22),
              SizedBox(width: 10),
              Text(
                'Empezar caminata',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _StepsNotice extends ConsumerWidget {
  const _StepsNotice(this.status);
  final StepsStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needs = status == StepsStatus.needsPermission;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            needs ? 'Activa el conteo de pasos' : 'No pudimos leer tus pasos',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            needs
                ? 'Pipo cuenta tus pasos todo el día, sin que inicies una caminata. Necesita tu permiso para leerlos.'
                : 'Los pasos se leen desde Health Connect (Android) o Salud (iPhone). Instálalo o prueba en un teléfono compatible.',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          if (needs) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () =>
                  ref.read(stepsProvider.notifier).refresh(ask: true),
              child: const Text('Dar permiso'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.p);
  final GameProfile p;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¡Hola, ${p.name}!',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Hoy es un gran día para caminar',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      CoinPill(p.coins),
      const SizedBox(width: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.mint,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          'Nv. ${p.level}',
          softWrap: false,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 14,
            color: AppColors.primary,
          ),
        ),
      ),
    ],
  );
}

/// Insignia de monedas (moneda dibujada + cantidad).
class CoinPill extends StatelessWidget {
  const CoinPill(this.coins, {super.key, this.big = false});
  final int coins;

  /// true: la versión de Premios (más ancha y con número de 15 px).
  final bool big;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: big ? 14 : 12, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1D6),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Svg(iconCoin, size: 18),
        const SizedBox(width: 6),
        Text(
          '$coins',
          style: TextStyle(
            fontWeight: big ? FontWeight.w900 : FontWeight.w800,
            fontSize: big ? 15 : 14,
            color: const Color(0xFF7A4B00),
          ),
        ),
      ],
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.mint,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 12,
        color: AppColors.primary,
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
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
  );
}

class _GoalBar extends StatelessWidget {
  const _GoalBar(this.label, this.value, this.progress, this.color);
  final String label, value;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.muted,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: progress.clamp(0, 1).toDouble(),
          minHeight: 10,
          color: color,
          backgroundColor: const Color(0xFFE3F1EA),
        ),
      ),
    ],
  );
}

class _Streak extends StatelessWidget {
  const _Streak(this.p);
  final GameProfile p;

  static const _labels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  // Número de día (sin horas, para que el horario de verano no cuente).
  static int _dn(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  /// 0 = hecho, 1 = hoy, 2 = pendiente. La racha son los [p.streak] días que
  /// terminan en el último día con la meta cumplida.
  int _state(int i) {
    final now = DateTime.now();
    final day = _dn(
      DateTime(now.year, now.month, now.day - (now.weekday - 1) + i),
    );
    final last = p.lastGoalDay;
    if (last != null && day <= _dn(last) && day > _dn(last) - p.streak) {
      return 0;
    }
    return day == _dn(now) ? 1 : 2;
  }

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Column(
      children: [
        Row(
          children: [
            const Svg(iconFlame, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Racha de ${p.streak} ${p.streak == 1 ? 'día' : 'días'}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const Text(
              '+20 XP hoy',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 7; i++)
              Column(
                children: [
                  _DayDot(_state(i)),
                  const SizedBox(height: 4),
                  Text(
                    _labels[i],
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    ),
  );
}

/// Círculo de un día de la racha: hecho (verde), hoy (sol) o pendiente (punteado).
class _DayDot extends StatelessWidget {
  const _DayDot(this.state);
  final int state;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 32,
    child: state == 2
        ? CustomPaint(painter: _DashedCirclePainter())
        : DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: state == 0 ? AppColors.ring : AppColors.sun,
            ),
          ),
  );
}

class _DashedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9DBDB0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    const dashes = 14;
    const sweep = 2 * 3.141592653589793 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * .62, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
