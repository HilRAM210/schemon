/// Tile logo merek: kotak gradien berisi tanda kalender-centang ala prototipe.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 36});

  /// Ukuran tile; tanda di dalamnya mengikuti proporsi prototipe (20/36).
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.light.primary.withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: CustomPaint(
        painter: const _LogoMark(),
        size: Size.square(size * 20 / 36),
      ),
    );
  }
}

/// Menyalin path SVG logo prototipe (viewBox 64x64, stroke 5, warna psoft).
class _LogoMark extends CustomPainter {
  const _LogoMark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFFCCFBF1);

    final body = Path()
      ..moveTo(20, 26)
      ..lineTo(44, 26)
      ..moveTo(20, 26)
      ..lineTo(20, 44)
      ..arcToPoint(
        const Offset(24, 48),
        radius: const Radius.circular(4),
        clockwise: false,
      )
      ..lineTo(40, 48)
      ..arcToPoint(
        const Offset(44, 44),
        radius: const Radius.circular(4),
        clockwise: false,
      )
      ..lineTo(44, 26);
    canvas.drawPath(body, paint);

    final ticks = Path()
      ..moveTo(24, 18)
      ..lineTo(24, 26)
      ..moveTo(40, 18)
      ..lineTo(40, 26);
    canvas.drawPath(ticks, paint);

    final check = Path()
      ..moveTo(27, 36)
      ..lineTo(32, 41)
      ..lineTo(41, 32);
    canvas.drawPath(check, paint);
  }

  @override
  bool shouldRepaint(_LogoMark oldDelegate) => false;
}
