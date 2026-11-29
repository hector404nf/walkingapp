import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend.dart';

/// XP necesaria por nivel. ponytail: lineal; hacerlo progresivo si el juego lo pide.
const xpPerLevel = 200;

/// Perfil de juego que calcula y guarda el servidor (XP, monedas, racha, meta).
class GameProfile {
  const GameProfile({
    this.name = 'Caminante',
    this.xp = 0,
    this.coins = 0,
    this.streak = 0,
    this.bestStreak = 0,
    this.dailyGoal = 10000,
    this.lastGoalDay,
    this.totalSteps = 0,
    this.walks = 0,
    this.totalDistanceM = 0,
    this.weeklyGoal,
    this.monthlyGoal,
    this.rewards = const [],
  });

  factory GameProfile.fromJson(Map<String, dynamic> j) => GameProfile(
    name: j['name'] as String,
    xp: j['xp'] as int,
    coins: j['coins'] as int,
    streak: j['streak'] as int,
    bestStreak: j['best_streak'] as int,
    dailyGoal: j['daily_goal'] as int,
    lastGoalDay: j['last_goal_day'] == null
        ? null
        : DateTime.parse(j['last_goal_day'] as String),
    totalSteps: j['total_steps'] as int,
    walks: j['walks'] as int,
    totalDistanceM: j['total_distance_m'] as int? ?? 0,
    weeklyGoal: j['week_goal'] as int?,
    monthlyGoal: j['month_goal'] as int?,
    rewards: [for (final r in (j['rewards'] as List? ?? const [])) r as String],
  );

  final String name;
  final int xp, coins, streak, bestStreak, dailyGoal, totalSteps, walks;
  final int totalDistanceM;
  final int? weeklyGoal,
      monthlyGoal; // vigentes, tal como las calcula el servidor
  final List<String> rewards; // ids de los premios ya canjeados
  final DateTime? lastGoalDay; // solo la fecha

  int get level => xp ~/ xpPerLevel + 1;

  /// Título del nivel, como en el diseño ("Nivel 7 · Explorador").
  String get title {
    const titles = ['Novato', 'Paseante', 'Caminante', 'Andarín', 'Explorador'];
    return level > titles.length ? 'Explorador' : titles[level - 1];
  }

  int get levelXp => xp % xpPerLevel;

  /// Metas semanal y mensual vigentes: las propias o, si no hay, 7× y 30× la diaria.
  int get weekGoal => weeklyGoal ?? dailyGoal * 7;
  int get monthGoal => monthlyGoal ?? dailyGoal * 30;
}

/// Perfil del usuario; sin cuenta devuelve el perfil vacío de invitado.
final profileProvider = FutureProvider<GameProfile>((ref) async {
  if (!signedIn) return const GameProfile();
  final r = await api('GET', '/me');
  if (r == null || r.statusCode != 200) throw Exception('me ${r?.statusCode}');
  return GameProfile.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
});

/// Canjea un premio con monedas. Devuelve el motivo si no se pudo, o null si salió bien.
Future<String?> redeemReward(WidgetRef ref, String id) async {
  try {
    final r = await api('POST', '/redeem', {'reward_id': id});
    if (r == null) return 'Inicia sesión para canjear';
    if (r.statusCode == 200) {
      ref.invalidate(profileProvider);
      return null;
    }
    return switch (r.statusCode) {
      402 => 'Te faltan monedas',
      409 => 'Ese premio ya es tuyo',
      _ => 'No se pudo canjear, intenta de nuevo',
    };
  } catch (_) {
    return 'Revisa tu conexión';
  }
}

/// Cambia la meta diaria (1.000 a 100.000 pasos) y recarga el perfil.
Future<void> setDailyGoal(WidgetRef ref, int goal) =>
    setGoal(ref, 'daily', goal);

/// Cambia la meta de un periodo ('daily', 'week' o 'month'). Con [goal] nulo, la
/// semanal o mensual vuelve a calcularse de la diaria.
Future<void> setGoal(WidgetRef ref, String period, int? goal) async {
  final r = await api('PUT', '/goal', {'period': period, 'goal': goal});
  if (r != null && r.statusCode == 200) ref.invalidate(profileProvider);
}
