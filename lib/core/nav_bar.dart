import 'package:flutter/material.dart';

import 'design_icons.dart';
import 'theme.dart';

/// Barra inferior del diseño: 72 px, blanca, con borde superior; el ítem activo
/// lleva el ícono dentro de una pastilla menta.
class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.selected, required this.onTap});

  /// 0 Inicio · 1 Mapa · 2 Metas · 3 Premios · 4 Perfil (-1: ninguno).
  final int selected;
  final ValueChanged<int> onTap;

  static final _items = [
    ('Inicio', iconHome),
    ('Mapa', iconMap),
    ('Metas', iconTarget),
    ('Premios', iconTrophy),
    ('Perfil', iconPerson),
  ];

  @override
  Widget build(BuildContext context) {
    final sunset = Theme.of(context).scaffoldBackgroundColor == SunsetColors.bg;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE3F1EA))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: _Item(
                      label: _items[i].$1,
                      icon: _items[i].$2,
                      active: i == selected,
                      pill: sunset ? SunsetColors.soft : AppColors.mint,
                      onTap: () => onTap(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.label,
    required this.icon,
    required this.active,
    required this.pill,
    required this.onTap,
  });
  final String label, icon;
  final bool active;
  final Color pill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : AppColors.muted;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 40,
        child: ExcludeSemantics(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: active ? pill : null,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Svg(icon, size: 22, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: color,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
