import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/backend.dart';
import 'core/dark_filter.dart';
import 'core/nav_bar.dart';
import 'core/settings.dart';
import 'core/theme.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/reset_password_screen.dart';
import 'features/goals/goals_screen.dart';
import 'features/history/history_screen.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/profile_repository.dart';
import 'features/profile/profile_screen.dart';
import 'features/rewards/rewards_screen.dart';
import 'features/walk/summary_screen.dart';
import 'features/walk/walk_detail_screen.dart';
import 'features/walk/walk_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (hasBackend) await session.load();
  runApp(const ProviderScope(child: WalkingApp()));
}

GoRoute _tab(String path, Widget screen) =>
    GoRoute(path: path, builder: (_, _) => screen);

final _router = GoRouter(
  // Con cuenta ya iniciada se salta la bienvenida.
  redirect: (_, state) =>
      state.matchedLocation == '/' && signedIn ? '/home' : null,
  routes: [
    GoRoute(path: '/', builder: (_, _) => const OnboardingScreen()),
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    GoRoute(
      path: '/signup',
      builder: (_, _) => const LoginScreen(signUp: true),
    ),
    GoRoute(path: '/reset', builder: (_, _) => const ResetPasswordScreen()),
    GoRoute(path: '/walk', builder: (_, _) => const WalkScreen()),
    GoRoute(path: '/summary', builder: (_, _) => const SummaryScreen()),
    GoRoute(
      path: '/walks/:id',
      builder: (_, s) => WalkDetailScreen(id: s.pathParameters['id']!),
    ),
    GoRoute(path: '/history', builder: (_, _) => const HistoryScreen()),
    StatefulShellRoute.indexedStack(
      builder: (context, _, shell) => Scaffold(
        body: shell,
        // Barra del diseño: Inicio · Mapa · Metas · Premios · Perfil. El shell tiene
        // 4 pestañas; "Mapa" (la 2.ª de la barra) abre la caminata a pantalla completa.
        bottomNavigationBar: AppNavBar(
          selected: const [0, 2, 3, 4][shell.currentIndex],
          onTap: (i) {
            if (i == 1) {
              context.push('/walk');
              return;
            }
            final branch = const {0: 0, 2: 1, 3: 2, 4: 3}[i]!;
            shell.goBranch(
              branch,
              initialLocation: branch == shell.currentIndex,
            );
          },
        ),
      ),
      branches: [
        StatefulShellBranch(routes: [_tab('/home', const HomeScreen())]),
        StatefulShellBranch(routes: [_tab('/goals', const GoalsScreen())]),
        StatefulShellBranch(routes: [_tab('/rewards', const RewardsScreen())]),
        StatefulShellBranch(routes: [_tab('/profile', const ProfileScreen())]),
      ],
    ),
  ],
);

class WalkingApp extends ConsumerWidget {
  const WalkingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El tema Atardecer es un premio: se aplica si ya lo canjeó.
    final sunset = ref.watch(
      profileProvider.select(
        (p) => p.value?.rewards.contains('sunset') ?? false,
      ),
    );
    final dark = ref.watch(settingsProvider.select((s) => s.dark));
    return MaterialApp.router(
      title: 'WalkingApp',
      theme: buildTheme(sunset: sunset),
      routerConfig: _router,
      // En pantallas anchas (web/tablet) la app se queda con ancho de teléfono.
      builder: (context, child) {
        final body = ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: child,
            ),
          ),
        );
        return dark
            ? ColorFiltered(colorFilter: darkFilter, child: body)
            : body;
      },
    );
  }
}
