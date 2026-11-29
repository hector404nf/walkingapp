import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/buttons.dart';
import '../../core/card.dart';
import '../../core/format.dart';
import '../../core/round_back.dart';
import '../../core/theme.dart';
import 'route_map.dart';
import 'walk_session.dart';
import 'walks_repository.dart';

/// Una caminata guardada: su ruta en el mapa y sus números.
class WalkDetailScreen extends ConsumerWidget {
  const WalkDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(walkDetailProvider(id));
    return Scaffold(
      body: d.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => SafeArea(
          child: Stack(
            children: [
              const Padding(padding: EdgeInsets.all(20), child: RoundBack()),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'No pudimos abrir la caminata',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlineButtonPill(
                      'Reintentar',
                      onTap: () => ref.invalidate(walkDetailProvider(id)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        data: (d) => Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  RouteMap(points: d.route, interactive: true),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [const RoundBack(), _Menu(d.walk)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _Stats(d.walk),
          ],
        ),
      ),
    );
  }
}

/// Botón "⋯" con las acciones de la caminata: ponerle nombre o borrarla.
class _Menu extends ConsumerWidget {
  const _Menu(this.w);
  final WalkRow w;

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final ctl = TextEditingController(text: w.name ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Nombre de la caminata'),
        content: TextField(
          controller: ctl,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(hintText: 'Ej. Vuelta al parque'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, ctl.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (name == null) return;
    final ok = await renameWalk(w.id, name);
    if (!context.mounted) return;
    if (ok) {
      ref.invalidate(walkDetailProvider(w.id));
      ref.invalidate(walksProvider);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar, intenta de nuevo')),
      );
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Borrar esta caminata?'),
        content: const Text(
          'Se borra la ruta. Los puntos que ganaste se quedan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Ahora no'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (sure != true) return;
    final ok = await deleteWalk(w.id);
    if (!context.mounted) return;
    if (ok) {
      ref.invalidate(walksProvider);
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo borrar, intenta de nuevo')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<String>(
    tooltip: 'Más opciones',
    onSelected: (v) =>
        v == 'rename' ? _rename(context, ref) : _delete(context, ref),
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'rename', child: Text('Ponerle nombre')),
      PopupMenuItem(value: 'delete', child: Text('Borrar caminata')),
    ],
    child: Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: const Icon(Icons.more_horiz_rounded, color: AppColors.ink),
    ),
  );
}

class _Stats extends StatelessWidget {
  const _Stats(this.w);
  final WalkRow w;

  @override
  Widget build(BuildContext context) {
    final time = Duration(seconds: w.durationS);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AppCard(
          radius: 24,
          child: Column(
            children: [
              Text(
                w.name ?? '${dayLabel(w.startedAt)} · ${fmtHm(w.startedAt)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _Stat(fmtKm(w.distanceM), 'Distancia'),
                  _Stat(fmtShortClock(time), 'Tiempo'),
                  _Stat(fmtInt(w.steps), 'Pasos'),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Ritmo ${fmtPace(time, w.distanceM.toDouble())} min/km · +${w.xp} XP',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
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
