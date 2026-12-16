/// Logo aplikasi: ikon Schemon dari aset (`assets/android`), dipakai di
/// header, halaman login, dan kartu kaki halaman Pengaturan.
library;

import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 36, this.radius});

  /// Ukuran tile logo.
  final double size;

  /// Radius sudut; default mengikuti proporsi ikon aset.
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius ?? size * 0.226),
      child: Image.asset(
        'assets/android/icon_192x192.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
