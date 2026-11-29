import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'design_icons.dart';
import 'theme.dart';

/// Botón redondo blanco de "volver" del diseño (44 px).
class RoundBack extends StatelessWidget {
  const RoundBack({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Volver',
    child: GestureDetector(
      onTap: () => context.canPop() ? context.pop() : context.go('/home'),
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
        child: Center(child: Svg(iconBack, size: 22, color: AppColors.ink)),
      ),
    ),
  );
}
