import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/backend.dart';
import '../../core/buttons.dart';
import '../../core/pipo.dart';
import '../../core/theme.dart';

/// Bienvenida (tablero "1 · Bienvenida" del diseño).
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.mint, AppColors.bg],
          stops: [0, .55],
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 36),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      const _Hero(),
                      const SizedBox(height: 20),
                      const Text(
                        'Camina. Juega.\nGana premios.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Cuenta tus pasos, mira tu ruta en el mapa y sube de nivel con Pipo.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Chip('Pasos diarios'),
                          _Chip('Mapa de tu ruta'),
                          _Chip('Rachas y medallas'),
                        ],
                      ),
                      const Spacer(),
                      const SizedBox(height: 20),
                      const _Dots(),
                      const SizedBox(height: 20),
                      PrimaryButton(
                        '¡Empezar!',
                        onTap: () =>
                            context.go(hasBackend ? '/signup' : '/home'),
                      ),
                      const SizedBox(height: 20),
                      TextButton(
                        onPressed: () =>
                            context.go(hasBackend ? '/login' : '/home'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          foregroundColor: AppColors.primary,
                          textStyle: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: const Text('Ya tengo cuenta'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Pipo grande sobre un círculo blanco con tres puntos de color alrededor.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 260,
    child: Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: .7),
            ),
          ),
        ),
        const Positioned(left: 8, top: 30, child: _Dot(34, AppColors.sun)),
        const Positioned(right: 14, top: 60, child: _Dot(22, AppColors.teal)),
        const Positioned(
          right: 40,
          bottom: 26,
          child: _Dot(16, AppColors.coral),
        ),
        const Positioned(left: 40, top: 34, child: Pipo(size: 180)),
      ],
    ),
  );
}

class _Dot extends StatelessWidget {
  const _Dot(this.size, this.color);
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

/// Indicador de páginas: una activa (24 px verde) y dos apagadas.
class _Dots extends StatelessWidget {
  const _Dots();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bar(24, AppColors.primary),
      SizedBox(width: 8),
      _Bar(8, Color(0xFFB9D8CB)),
      SizedBox(width: 8),
      _Bar(8, Color(0xFFB9D8CB)),
    ],
  );
}

class _Bar extends StatelessWidget {
  const _Bar(this.width, this.color);
  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 8,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(999),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: AppColors.primary,
      ),
    ),
  );
}
