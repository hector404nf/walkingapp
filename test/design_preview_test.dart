import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart'
    show FontLoader, PlatformViewCreatedCallback, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:walkingapp/core/dark_filter.dart';
import 'package:walkingapp/core/nav_bar.dart';
import 'package:walkingapp/features/goals/goals_screen.dart';
import 'package:walkingapp/features/history/history_screen.dart';
import 'package:walkingapp/features/rewards/rewards_screen.dart';
import 'package:walkingapp/features/profile/profile_screen.dart';
import 'package:walkingapp/features/walk/summary_screen.dart';
import 'package:walkingapp/features/walk/walks_repository.dart';
import 'package:walkingapp/features/walk/walk_controller.dart';
import 'package:walkingapp/features/walk/walk_screen.dart';
import 'package:walkingapp/features/walk/walk_session.dart';
import 'package:walkingapp/core/theme.dart';
import 'package:walkingapp/features/home/home_screen.dart';
import 'package:walkingapp/features/onboarding/onboarding_screen.dart';
import 'package:walkingapp/features/profile/profile_repository.dart';
import 'package:walkingapp/features/steps/steps_controller.dart';

/// Dibuja las pantallas de la app con la fuente real y los datos de ejemplo del
/// diseño, para compararlas con el canvas "WalkingApp Diseño". Solo corre si se
/// pide: PREVIEW=1 flutter test test/design_preview_test.dart
/// Las imágenes quedan en build/design_preview/.
class _FakeSteps extends StepsController {
  @override
  StepsState build() => const StepsState(
    status: StepsStatus.ok,
    today: 7420,
    week: 41200,
    month: 148000,
  );
}

final _profile = GameProfile(
  name: 'Alex',
  xp: 1840,
  coins: 240,
  streak: 12,
  bestStreak: 21,
  lastGoalDay: DateTime.now().subtract(const Duration(days: 1)),
  totalSteps: 412300,
  walks: 38,
);

Future<void> _show(
  WidgetTester t,
  String name,
  Widget screen, {
  WalkState walk = const WalkState(),
  bool dark = false,
}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        stepsProvider.overrideWith(_FakeSteps.new),
        profileProvider.overrideWith((ref) async => _profile),
        walkProvider.overrideWith(() => _FakeWalk(walk)),
        walksProvider.overrideWith((ref) async => _walks),
        lastDaysProvider.overrideWith(
          (ref, n) async => n == 1
              ? [7420]
              : n == 7
              ? [6800, 4200, 11200, 6400, 9200, 7420, 0]
              : [for (var i = 0; i < 30; i++) 3000 + (i * 997) % 9000],
        ),
      ],
      child: RepaintBoundary(
        key: const Key('shot'),
        child: ColorFiltered(
          colorFilter: dark
              ? darkFilter
              : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            home: screen,
          ),
        ),
      ),
    ),
  );
  // flutter_svg decodifica de forma asíncrona: se le da tiempo real.
  for (var i = 0; i < 4; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
  await t.runAsync(() async {
    final boundary = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('shot')),
    );
    final img = await boundary.toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/design_preview/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Widget _withNav(Widget body, int selected) => Scaffold(
  body: body,
  bottomNavigationBar: AppNavBar(selected: selected, onTap: (_) {}),
);

void main() {
  // Solo corre con PREVIEW=1: no es una prueba, es una vista previa.
  final skip = Platform.environment['PREVIEW'] != '1';

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loader = FontLoader('Nunito')
      ..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'));
    await loader.load();
  });

  setUp(() => GoogleMapsFlutterPlatform.instance = _FakeMaps());

  testWidgets(
    'bienvenida',
    (t) => _show(t, 'onboarding', const OnboardingScreen()),
    skip: skip,
  );
  testWidgets(
    'inicio',
    (t) => _show(t, 'home', _withNav(const HomeScreen(), 0)),
    skip: skip,
  );
  testWidgets(
    'inicio oscuro',
    (t) => _show(t, 'home_dark', _withNav(const HomeScreen(), 0), dark: true),
    skip: skip,
  );
  testWidgets(
    'caminata sin grabar',
    (t) => _show(t, 'walk_idle', const WalkScreen()),
    skip: skip,
  );
  testWidgets(
    'caminata grabando',
    (t) => _show(t, 'walk_running', const WalkScreen(), walk: _runningWalk),
    skip: skip,
  );
  testWidgets(
    'historial',
    (t) => _show(t, 'history', const HistoryScreen()),
    skip: skip,
  );
  testWidgets(
    'perfil',
    (t) => _show(t, 'profile', _withNav(const ProfileScreen(), 4)),
    skip: skip,
  );
  testWidgets(
    'metas',
    (t) => _show(t, 'goals', _withNav(const GoalsScreen(), 2)),
    skip: skip,
  );
  testWidgets(
    'premios',
    (t) => _show(t, 'rewards', _withNav(const RewardsScreen(), 3)),
    skip: skip,
  );
  testWidgets(
    'resumen',
    (t) => _show(t, 'summary', const SummaryScreen(), walk: _finishedWalk),
    skip: skip,
  );
}

/// Mapa de reemplazo para la vista previa: el mapa real de Google no existe en pruebas.
class _FakeMaps extends GoogleMapsFlutterPlatform {
  @override
  Widget buildViewWithConfiguration(
    int creationId,
    PlatformViewCreatedCallback onPlatformViewCreated, {
    required MapWidgetConfiguration widgetConfiguration,
    MapConfiguration mapConfiguration = const MapConfiguration(),
    MapObjects mapObjects = const MapObjects(),
  }) => const ColoredBox(color: Color(0xFFE9F3E4));
}

class _FakeWalk extends WalkController {
  _FakeWalk(this._state);
  final WalkState _state;
  @override
  WalkState build() => _state;
}

final _walks = [
  WalkRow('a', DateTime(2026, 11, 14, 17, 5), 2830, 3240, 4310, const [
    (0, 0),
    (.4, .2),
    (.5, .5),
    (.9, .6),
    (1, 1),
  ]),
  WalkRow('b', DateTime(2026, 11, 13, 8, 10), 3720, 5100, 6820, const [
    (.2, 0),
    (.1, .4),
    (.5, .5),
    (.3, .8),
    (.9, 1),
  ]),
  WalkRow('c', DateTime(2026, 11, 11, 20, 0), 2160, 2800, 3750, const [
    (1, 0),
    (.8, .3),
    (.5, .5),
    (.3, .8),
    (0, 1),
  ]),
];

final _t0 = DateTime.now().subtract(const Duration(minutes: 47));
final _runningWalk = WalkState(
  running: true,
  elapsed: const Duration(minutes: 42, seconds: 15),
  distanceM: 3240,
  startedAt: _t0,
  here: TrackPoint(-25.26, -57.57, DateTime.now(), accuracy: 5),
  points: [
    TrackPoint(-25.2637, -57.5759, _t0, accuracy: 5),
    TrackPoint(-25.2650, -57.5770, _t0, accuracy: 5),
  ],
);
final _finishedWalk = WalkState(
  elapsed: const Duration(minutes: 47, seconds: 10),
  distanceM: 3240,
  startedAt: _t0,
  endedAt: DateTime.now(),
  points: [
    TrackPoint(-25.2637, -57.5759, _t0, accuracy: 5),
    TrackPoint(-25.2650, -57.5770, _t0, accuracy: 5),
  ],
);
