import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Anillo de progreso (0..1) con contenido centrado, con las medidas del diseño:
/// el círculo del SVG original (radio 84 y trazo 16 sobre 200) para el anillo
/// grande y (radio 23 y trazo 7 sobre 56) para los pequeños de Metas.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 184,
    this.color = AppColors.ring,
    this.small = false,
    this.child,
  });

  final double progress;
  final double size;
  final Color color;

  /// true: proporciones del anillo pequeño (Metas).
  final bool small;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${(progress * 100).round()}% de la meta',
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(progress.clamp(0, 1), color, small),
        child: child == null
            ? null
            : Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: child),
              ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, this.color, this.small);
  final double progress;
  final Color color;
  final bool small;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final radius = s * (small ? 23 / 56 : 84 / 200);
    final stroke = s * (small ? 7 / 56 : 16 / 200);
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: radius,
    );
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, p(const Color(0xFFE3F1EA)));
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        p(color),
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.small != small;
}
