import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/backend.dart';
import '../../core/card.dart';
import '../../core/design_icons.dart';
import '../../core/pipo_voice.dart';
import '../../core/reminders.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../steps/steps_controller.dart';
import '../walk/walks_repository.dart';
import 'celebrate.dart';
import 'delete_account_dialog.dart';
import 'my_pipo.dart';
import 'profile_repository.dart';

const _red = Color(0xFFB8321A);

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider).value ?? const GameProfile();
    final set = ref.watch(settingsProvider);
    final stepsOk =
        ref.watch(stepsProvider.select((s) => s.status)) == StepsStatus.ok;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.mint,
                shape: BoxShape.circle,
              ),
              child: const Center(child: MyPipo(size: 64)),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              p.name,
              style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Nivel ${p.level} · ${p.title}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _Stat('${(p.totalDistanceM / 1000).round()} km', 'Recorridos'),
              const SizedBox(width: 10),
              _Stat('${p.walks}', 'Caminatas'),
              const SizedBox(width: 10),
              _Stat('${p.bestStreak}', 'Racha máx.'),
            ],
          ),
          const SizedBox(height: 14),
          _Row(
            'Historial y estadísticas',
            trailing: Svg(iconChevron, size: 20, color: AppColors.muted),
            onTap: () => context.push('/history'),
          ),
          _Row(
            'Recordatorio diario',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (set.remind)
                  GestureDetector(
                    onTap: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(hour: set.remindHour, minute: 0),
                      );
                      if (t == null) return;
                      ref.read(settingsProvider.notifier).setHour(t.hour);
                      unawaited(ref.read(stepsProvider.notifier).resync());
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Text(
                        '${set.remindHour.toString().padLeft(2, '0')}:00',
                        style: _value,
                      ),
                    ),
                  ),
                _Toggle(
                  value: set.remind,
                  onChanged: (v) async {
                    // Al activarlo se pide el permiso de notificaciones.
                    if (v && !await askReminderPermission()) return;
                    ref.read(settingsProvider.notifier).setRemind(v);
                    unawaited(ref.read(stepsProvider.notifier).resync());
                  },
                ),
              ],
            ),
          ),
          _Row(
            'Tono de Pipo',
            trailing: Text(toneNames[set.tone]!, style: _value),
            onTap: () async {
              final t = await showModalBottomSheet<PipoTone>(
                context: context,
                builder: (c) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final tone in PipoTone.values)
                        ListTile(
                          title: Text(
                            toneNames[tone]!,
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            pipoLine(tone, PipoMood.behind, left: 3200),
                          ),
                          trailing: tone == set.tone
                              ? const Icon(Icons.check_rounded)
                              : null,
                          onTap: () => Navigator.pop(c, tone),
                        ),
                    ],
                  ),
                ),
              );
              if (t == null) return;
              ref.read(settingsProvider.notifier).setTone(t);
              unawaited(ref.read(stepsProvider.notifier).resync());
            },
          ),
          const _Row('Unidades', trailing: Text('Kilómetros', style: _value)),
          _Row(
            'Permisos de ubicación y actividad',
            trailing: Text(
              stepsOk ? 'Activos' : 'Revisar',
              style: _value.copyWith(
                color: stepsOk ? AppColors.primary : AppColors.coral,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _Row(
            'Modo oscuro',
            trailing: _Toggle(
              value: set.dark,
              onChanged: ref.read(settingsProvider.notifier).setDark,
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: TextButton(
              onPressed: () async {
                await session.signOut();
                // El perfil en memoria es del usuario anterior.
                forgetSeenProfile();
                ref.invalidate(profileProvider);
                if (context.mounted) context.go('/');
              },
              style: TextButton.styleFrom(foregroundColor: _red),
              child: const Text(
                'Cerrar sesión',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          // Las tiendas de apps exigen poder borrar la cuenta desde la propia app.
          if (signedIn)
            Center(
              child: TextButton(
                onPressed: () async {
                  final deleted = await showDeleteAccountDialog(context);
                  if (!deleted || !context.mounted) return;
                  forgetSeenProfile();
                  ref.invalidate(profileProvider);
                  ref.invalidate(walksProvider);
                  context.go('/');
                },
                style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                child: const Text(
                  'Borrar mi cuenta',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Interruptor del diseño: pista verde, círculo blanco.
class _Toggle extends StatelessWidget {
  const _Toggle({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    child: GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 48,
        height: 28,
        padding: const EdgeInsets.all(3),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: value ? AppColors.primary : const Color(0xFFC9D6CF),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    ),
  );
}

const _value = TextStyle(
  fontSize: 15,
  fontWeight: FontWeight.w700,
  color: AppColors.muted,
);

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: AppCard(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Fila de ajustes del diseño: tarjeta blanca de 56 px con título y valor a la derecha.
class _Row extends StatelessWidget {
  const _Row(this.title, {required this.trailing, this.onTap});
  final String title;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AppCard(
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              trailing,
            ],
          ),
        ),
      ),
    ),
  );
}
