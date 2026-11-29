import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend.dart';
import '../../core/card.dart';
import '../../core/design_icons.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../home/home_screen.dart' show CoinPill;
import '../profile/profile_repository.dart';

// Los precios los fija el servidor (api.ts, REWARDS); aquí solo se muestran y deben coincidir.
// El gorro y el explorador cambian a Pipo (MyPipo); el Atardecer cambia el fondo,
// los botones y la barra inferior (buildTheme en theme.dart).
// (id, nombre, precio, color del recuadro, color del texto)
const _prizes = [
  ('hat', 'Gorro de Pipo', 300, Color(0xFFFFE5DE), Color(0xFF7A1F0E)),
  ('sunset', 'Tema Atardecer', 500, Color(0xFFFFF0D6), Color(0xFF7A4A00)),
  ('explorer', 'Pipo explorador', 800, Color(0xFFDFF3F8), Color(0xFF0E6F7A)),
];

/// Pregunta antes de gastar monedas. Se cierra con el contexto del propio
/// diálogo: con el de la pantalla se cerraba la pantalla y quedaba en blanco.
Future<bool> confirmRedeem(BuildContext context, String name, int cost) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('¿Canjear "$name"?'),
        content: Text('Se descuentan $cost monedas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Ahora no'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Canjear'),
          ),
        ],
      ),
    ) ??
    false;

Future<void> _redeem(
  BuildContext context,
  WidgetRef ref,
  String id,
  String name,
  int cost,
) async {
  if (!await confirmRedeem(context, name, cost) || !context.mounted) return;
  final error = await redeemReward(ref, id);
  if (!context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(error ?? '¡$name ya es tuyo!')));
}

/// Medallas que se ganan solas con lo que ya guarda el perfil.
/// (nombre, ganada, progreso si está bloqueada)
List<(String, bool, String)> _medals(GameProfile p) => [
  ('Primeros pasos', p.totalSteps > 0, 'Bloqueada'),
  ('Primera caminata', p.walks >= 1, 'Bloqueada'),
  ('Racha 3', p.bestStreak >= 3, '${p.bestStreak} / 3'),
  ('Racha 7', p.bestStreak >= 7, '${p.bestStreak} / 7'),
  ('Nivel 5', p.level >= 5, 'Nivel ${p.level} / 5'),
  (
    '100.000 pasos',
    p.totalSteps >= 100000,
    '${fmtInt(p.totalSteps)} / 100.000',
  ),
];

// Colores de medalla del diseño: dorada, verde, turquesa.
const _medalColors = [
  ('#FFB547', '#F2674A'),
  ('#19B27A', '#0B7F59'),
  ('#12A5B5', '#0E6F7A'),
];

class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider).value ?? const GameProfile();
    final next =
        p.level * xpPerLevel; // XP total donde empieza el nivel siguiente
    final medals = _medals(p);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Premios',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                ),
              ),
              CoinPill(p.coins),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        'Nivel ${p.level} · ${p.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Text(
                      '${fmtInt(p.xp)} / ${fmtInt(next)} XP',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: p.levelXp / xpPerLevel,
                    minHeight: 12,
                    color: AppColors.sun,
                    backgroundColor: const Color(0x4DFFFFFF),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${xpPerLevel - p.levelXp} XP para el nivel ${p.level + 1}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Medallas',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.1,
            children: [
              for (var i = 0; i < medals.length; i++)
                _Medal(
                  name: medals[i].$1,
                  got: medals[i].$2,
                  progress: medals[i].$3,
                  colors: _medalColors[i % 3],
                ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Tienda de Pipo',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.25,
            children: [
              for (final (id, name, cost, tile, ink) in _prizes)
                _Prize(
                  name: name,
                  cost: cost,
                  tile: tile,
                  ink: ink,
                  owned: p.rewards.contains(id),
                  coins: p.coins,
                  // Sin cuenta no hay nada que canjear.
                  onTap: p.rewards.contains(id) || !signedIn || p.coins < cost
                      ? null
                      : () => _redeem(context, ref, id, name, cost),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Medal extends StatelessWidget {
  const _Medal({
    required this.name,
    required this.got,
    required this.progress,
    required this.colors,
  });
  final String name, progress;
  final bool got;
  final (String, String) colors;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: got ? Colors.white : const Color(0xFFE9F0EC),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Svg(
          got ? medalSvg(colors.$1, colors.$2) : medalSvg('#C9D6CF', '#B5C4BC'),
          size: 52,
        ),
        const SizedBox(height: 4),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: got ? AppColors.ink : AppColors.muted,
          ),
        ),
        if (!got)
          Text(
            progress,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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

class _Prize extends StatelessWidget {
  const _Prize({
    required this.name,
    required this.cost,
    required this.tile,
    required this.ink,
    required this.owned,
    required this.coins,
    required this.onTap,
  });
  final String name;
  final int cost, coins;
  final Color tile, ink;
  final bool owned;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final canBuy = !owned && coins >= cost;
    return AppCard(
      radius: 24,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tile,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: double.infinity,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: canBuy ? AppColors.primary : AppColors.mint,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                owned
                    ? 'Tuyo'
                    : canBuy
                    ? 'Canjear · $cost'
                    : 'Faltan ${cost - coins}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: canBuy ? Colors.white : AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
