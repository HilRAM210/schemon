/// Ilustrasi state kosong ala prototipe (kalender dengan pensil centang).
library;

import 'package:flutter/material.dart';

class EmptyIllustration extends StatelessWidget {
  const EmptyIllustration({super.key, this.size = 112});

  /// Lebar ilustrasi; tinggi mengikuti rasio viewBox 120x100.
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant
        .withValues(alpha: 0.7);
    final surface = Theme.of(context).colorScheme.surface;
    return CustomPaint(
      size: Size(size, size * 100 / 120),
      painter: _EmptyPainter(color: color, surface: surface),
    );
  }
}

class _EmptyPainter extends CustomPainter {
  const _EmptyPainter({required this.color, required this.surface});

  final Color color;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 120;
    canvas.scale(s);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    // Badan kalender.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(22, 18, 64, 62),
        const Radius.circular(10),
      ),
      stroke,
    );
    void line(double x1, double y1, double x2, double y2, {double? alpha}) {
      canvas.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        alpha == null ? stroke : stroke
          ..color = color.withValues(alpha: alpha),
      );
    }

    line(22, 34, 86, 34);
    line(38, 12, 38, 24);
    line(70, 12, 70, 24);
    line(34, 48, 46, 48, alpha: 0.55);
    line(34, 60, 54, 60, alpha: 0.55);

    // Lingkaran centang di kanan bawah.
    final circleFill = Paint()..color = surface;
    canvas.drawCircle(const Offset(88, 70), 16, circleFill);
    canvas.drawCircle(const Offset(88, 70), 16, stroke);
    line(82, 70, 86, 74);
    line(86, 74, 94, 66);
    line(100, 82, 110, 92);
  }

  @override
  bool shouldRepaint(_EmptyPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.surface != surface;
}
