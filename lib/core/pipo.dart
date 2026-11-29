import 'package:flutter/material.dart';

import 'theme.dart';

/// Mascota Pipo, dibujada sobre el mismo viewBox 64x64 del diseño.
class Pipo extends StatelessWidget {
  /// [hat] y [scarf] son los premios que se canjean con monedas.
  const Pipo({super.key, this.size = 64, this.hat = false, this.scarf = false});
  final double size;
  final bool hat, scarf;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Pipo, la mascota',
    child: CustomPaint(
      size: Size.square(size),
      painter: _PipoPainter(hat: hat, scarf: scarf),
    ),
  );
}

class _PipoPainter extends CustomPainter {
  const _PipoPainter({required this.hat, required this.scarf});
  final bool hat, scarf;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    Paint fill(Color c) => Paint()..color = c;

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(32, 58), width: 32, height: 8),
      fill(AppColors.ink.withValues(alpha: .08)),
    );
    final body = Path()
      ..moveTo(12, 34)
      ..cubicTo(12, 21, 21, 12, 32, 12)
      ..cubicTo(43, 12, 52, 21, 52, 34)
      ..cubicTo(52, 44, 44, 52, 32, 52)
      ..cubicTo(20, 52, 12, 44, 12, 34)
      ..close();
    canvas.drawPath(body, fill(AppColors.ring));
    for (final x in [25.0, 39.0]) {
      canvas.drawCircle(Offset(x, 32), 4, fill(Colors.white));
      canvas.drawCircle(Offset(x + 1, 33), 2, fill(AppColors.ink));
    }
    canvas.drawPath(
      Path()
        ..moveTo(26, 41)
        ..quadraticBezierTo(32, 46, 38, 41),
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    // Con gorro, la hojita queda tapada: no se dibuja para que no asome.
    if (!hat) {
      canvas.drawPath(
        Path()
          ..moveTo(32, 12)
          ..cubicTo(30, 6, 34, 3, 38, 3)
          ..cubicTo(37, 7, 36, 10, 32, 12)
          ..close(),
        fill(AppColors.primary),
      );
    }
    if (scarf) {
      // Bufanda de explorador: franja alrededor del cuerpo y una punta que cuelga
      // por detrás de los pies.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(15, 43, 34, 6),
          const Radius.circular(3),
        ),
        fill(AppColors.teal),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(40, 46, 6, 12),
          const Radius.circular(3),
        ),
        fill(AppColors.teal),
      );
    }
    for (final x in [16.0, 34.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 50, 14, 8),
          const Radius.circular(4),
        ),
        fill(AppColors.sun),
      );
    }
    if (hat) {
      // Gorro con pompón; tapa la hojita de la cabeza.
      canvas.drawPath(
        Path()
          ..moveTo(17, 23)
          ..cubicTo(17, 10, 26, 6, 32, 6)
          ..cubicTo(38, 6, 47, 10, 47, 23)
          ..close(),
        fill(AppColors.coral),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(15, 20, 34, 6),
          const Radius.circular(3),
        ),
        fill(AppColors.sun),
      );
      canvas.drawCircle(const Offset(32, 5), 3.5, fill(Colors.white));
    }
  }

  @override
  bool shouldRepaint(covariant _PipoPainter old) =>
      old.hat != hat || old.scarf != scarf;
}
