import 'package:flutter/material.dart';

import 'theme.dart';

/// Sombras de las tarjetas del diseño: ninguna (Historial, Perfil, Premios), suave
/// (0 4 14 al 5 %) y la de la tarjeta principal (0 6 20 al 7 %).
enum CardShadow { none, soft, hero }

/// Tarjeta blanca redondeada que usan todas las pantallas.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.radius = 20,
    this.padding = const EdgeInsets.all(16),
    this.shadow = CardShadow.soft,
  });
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final CardShadow shadow;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: switch (shadow) {
        CardShadow.none => null,
        CardShadow.soft => [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
        CardShadow.hero => [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .07),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      },
    ),
    child: child,
  );
}

/// Encabezado de pantalla.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Text(
      title,
      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
    ),
  );
}
