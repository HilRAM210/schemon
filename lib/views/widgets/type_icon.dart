/// Tile icon tipe jadwal: icon di atas kotak warna tipe dengan alpha rendah.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../models/enums.dart';
import '../../models/schedule_type.dart';
import '../../utils/app_icons.dart';

class TypeIcon extends StatelessWidget {
  const TypeIcon({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
  });

  /// Nama icon wire (lucide), mis. `receipt-text`.
  final String icon;
  final TypeColor color;
  final double size;

  factory TypeIcon.fromType(ScheduleType type, {Key? key, double size = 44}) {
    return TypeIcon(key: key, icon: type.icon, color: type.color, size: size);
  }

  factory TypeIcon.fromSummary(
    TypeSummary summary, {
    Key? key,
    double size = 44,
  }) {
    return TypeIcon(
      key: key,
      icon: summary.icon,
      color: TypeColor.fromWire(summary.color),
      size: size,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.typeColor(color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size >= 36 ? 12 : 8),
      ),
      child: Icon(
        iconFromWire(icon),
        color: tint,
        size: size >= 44 ? 22 : (size >= 36 ? 20 : 18),
      ),
    );
  }
}
