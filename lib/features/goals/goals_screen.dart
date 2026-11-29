import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend.dart';
import '../../core/card.dart';
import '../../core/design_icons.dart';
import '../../core/format.dart';
import '../../core/progress_ring.dart';
import '../../core/theme.dart';
import '../profile/profile_repository.dart';
import '../steps/steps_controller.dart';

/// Paso para subir o bajar la meta diaria.
const _goalStep = 1000;

/// Metas rápidas del diseño.
const _presets = [(5000, 'Suave'), (10000, 'Activo'), (15000, 'Pro')];

const _tealDark = Color(0xFF0E6F7A);
const _sunDark = Color(0xFF7A4A00);
const _roseSoft = Color(0xFFFFE5DE);
const _roseDark = Color(0xFF7A1F0E);

const _minusSvg =
    '<svg viewBox="0 0 24 24"><rect x="5" y="10.5" width="14" height="3" rx="1.5" fill="currentColor"/></svg>';
const _plusSvg =
    '<svg viewBox="0 0 24 24"><rect x="5" y="10.5" width="14" height="3" rx="1.5" fill="currentColor"/><rect x="10.5" y="5" width="3" height="14" rx="1.5" fill="currentColor"/></svg>';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(stepsProvider);
    final p = ref.watch(profileProvider).value ?? const GameProfile();
    final now = DateTime.now();
    final weekDays = 7 - now.weekday; // la semana va de lunes a domingo
    final monthDays = DateTime(now.year, now.month + 1, 0).day - now.day;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          const Text(
            'Mis metas',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          const Text(
            'Elige un reto que te motive, ¡tú decides!',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 16),
          _DailyCard(goal: p.dailyGoal, steps: st.today),
          const SizedBox(height: 14),
          _PeriodCard(
            label: 'SEMANAL',
            color: AppColors.teal,
            labelColor: _tealDark,
            steps: st.week,
            goal: p.weekGoal,
            daysLeft: weekDays,
            leftLabel: 'Te faltan',
            soft: const Color(0xFFDFF3F8),
            onEdit: signedIn
                ? () => _editGoal(context, ref, 'week', 'semanal', p.weekGoal)
                : null,
          ),
          const SizedBox(height: 14),
          _PeriodCard(
            label: 'MENSUAL',
            color: AppColors.sun,
            labelColor: _sunDark,
            steps: st.month,
            goal: p.monthGoal,
            daysLeft: monthDays,
            leftLabel: 'Faltan',
            soft: const Color(0xFFFFF0D6),
            onEdit: signedIn
                ? () => _editGoal(context, ref, 'month', 'mensual', p.monthGoal)
                : null,
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _roseSoft,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Svg(medalSvg('#F2674A', '#B8321A'), size: 30),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'Cumple tu meta semanal y gana +150 XP y 30 monedas',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _roseDark,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Meta diaria: anillo, – / + y metas rápidas. Se guarda en la cuenta.
class _DailyCard extends ConsumerWidget {
  const _DailyCard({required this.goal, required this.steps});
  final int goal, steps;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // La meta se guarda en la cuenta: sin sesión no se puede cambiar.
    final canEdit = signedIn;
    return AppCard(
      radius: 28,
      shadow: CardShadow.hero,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProgressRing(
                progress: goal == 0 ? 0 : steps / goal,
                size: 56,
                small: true,
                color: AppColors.ring,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DIARIA',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${fmtInt(goal)} pasos',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _Step(
                icon: _minusSvg,
                label: 'Bajar meta',
                filled: false,
                onTap: canEdit && goal > _goalStep
                    ? () => setDailyGoal(ref, goal - _goalStep)
                    : null,
              ),
              const SizedBox(width: 12),
              _Step(
                icon: _plusSvg,
                label: 'Subir meta',
                filled: true,
                onTap: canEdit && goal < 100000
                    ? () => setDailyGoal(ref, goal + _goalStep)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (v, name) in _presets)
                GestureDetector(
                  onTap: canEdit && v != goal
                      ? () => setDailyGoal(ref, v)
                      : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: v == goal
                          ? AppColors.primary
                          : const Color(0xFFF1F8F4),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      '${fmtInt(v)} · $name',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: v == goal ? Colors.white : AppColors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (!canEdit)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Inicia sesión para cambiarla',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Botón redondo – / + de 44 px.
class _Step extends StatelessWidget {
  const _Step({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
  });
  final String icon, label;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? .4 : 1,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: filled ? AppColors.primary : AppColors.mint,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Svg(
              icon,
              size: 24,
              color: filled ? Colors.white : AppColors.primary,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Meta semanal o mensual: anillo, total y cuánto falta. Se calcula de la diaria.
class _PeriodCard extends StatelessWidget {
  const _PeriodCard({
    required this.label,
    required this.color,
    required this.labelColor,
    required this.steps,
    required this.goal,
    required this.daysLeft,
    required this.leftLabel,
    required this.soft,
    required this.onEdit,
  });
  final String label, leftLabel;
  final Color color, labelColor, soft;
  final int steps, goal, daysLeft;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final left = (goal - steps).clamp(0, goal);
    final days = daysLeft == 0
        ? 'último día'
        : daysLeft == 1
        ? '1 día'
        : '$daysLeft días';
    return AppCard(
      radius: 28,
      shadow: CardShadow.hero,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          ProgressRing(
            progress: goal == 0 ? 0 : steps / goal,
            size: 56,
            small: true,
            color: color,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: labelColor,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${fmtInt(goal)} pasos',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  left == 0
                      ? '¡Meta cumplida!'
                      : '$leftLabel ${fmtInt(left)} · $days',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (onEdit != null)
            GestureDetector(
              onTap: onEdit,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: soft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Editar',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: labelColor,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cambia la meta semanal o mensual. Vacío o "Automática" la vuelve a calcular
/// de la diaria.
Future<void> _editGoal(
  BuildContext context,
  WidgetRef ref,
  String period,
  String name,
  int current,
) async {
  final ctl = TextEditingController(text: '$current');
  // (guardar?, valor): "Automática" devuelve (true, null).
  final r = await showDialog<(bool, int?)>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Meta $name'),
      content: TextField(
        controller: ctl,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(suffixText: 'pasos'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, (true, null)),
          child: const Text('Automática'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, (true, int.tryParse(ctl.text))),
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
  if (r == null || !context.mounted) return;
  final (_, value) = r;
  final (min, max) = period == 'week' ? (7000, 700000) : (30000, 3000000);
  if (value != null && (value < min || value > max)) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Elige entre ${fmtInt(min)} y ${fmtInt(max)} pasos'),
      ),
    );
    return;
  }
  await setGoal(ref, period, value);
}
