import 'package:flutter/material.dart';

import 'theme.dart';

/// Botón principal del diseño: pastilla verde con sombra verde.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
    this.label, {
    super.key,
    required this.onTap,
    this.height = 56,
    this.fontSize = 18,
    this.leading,
  });
  final String label;
  final VoidCallback? onTap;
  final double height, fontSize;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(999),
      boxShadow: onTap == null
          ? null
          : [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: .3),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
    ),
    child: Material(
      color: onTap == null ? const Color(0xFF9DBDB0) : AppColors.primary,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 10)],
              Text(
                label,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Botón secundario del diseño: pastilla blanca con borde verde de 2 px.
class OutlineButtonPill extends StatelessWidget {
  const OutlineButtonPill(
    this.label, {
    super.key,
    required this.onTap,
    this.height = 52,
    this.fontSize = 16,
  });
  final String label;
  final VoidCallback onTap;
  final double height, fontSize;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const StadiumBorder(
      side: BorderSide(color: AppColors.primary, width: 2),
    ),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    ),
  );
}
