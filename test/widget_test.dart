import 'dart:ui' show Size;

import 'package:flutter/material.dart' show Scaffold, Theme;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingapp/core/theme.dart';
import 'package:walkingapp/features/profile/profile_repository.dart';
import 'package:walkingapp/features/steps/steps_controller.dart';
import 'package:walkingapp/main.dart';

/// Pasos de ejemplo: los tests no tienen Health Connect.
class _FakeSteps extends StepsController {
  @override
  StepsState build() => const StepsState(
    status: StepsStatus.ok,
    today: 7420,
    week: 41200,
    month: 148000,
  );
}

void main() {
  testWidgets('con el premio Atardecer la app cambia de fondo', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          stepsProvider.overrideWith(_FakeSteps.new),
          profileProvider.overrideWith(
            (ref) async => const GameProfile(rewards: ['sunset']),
          ),
        ],
        child: const WalkingApp(),
      ),
    );
    await tester.pumpAndSettle();
    final bg = Theme.of(
      tester.element(find.byType(Scaffold).first),
    ).scaffoldBackgroundColor;
    expect(bg, SunsetColors.bg);
  });

  testWidgets('sin el premio el fondo es el verde de siempre', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [stepsProvider.overrideWith(_FakeSteps.new)],
        child: const WalkingApp(),
      ),
    );
    await tester.pumpAndSettle();
    final bg = Theme.of(
      tester.element(find.byType(Scaffold).first),
    ).scaffoldBackgroundColor;
    expect(bg, AppColors.bg);
  });

  testWidgets('bienvenida lleva al inicio', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [stepsProvider.overrideWith(_FakeSteps.new)],
        child: const WalkingApp(),
      ),
    );
    expect(find.text('¡Empezar!'), findsOneWidget);

    await tester.tap(find.text('¡Empezar!'));
    await tester.pumpAndSettle();
    expect(find.text('¡Hola, Caminante!'), findsOneWidget);
    expect(find.text('7.420'), findsOneWidget);
  });
}
