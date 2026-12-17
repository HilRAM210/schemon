/// Batas lebar konten untuk layar lebar (tablet): konten tetap di tengah
/// dengan lebar maksimum agar nyaman dibaca, sementara di ponsel tidak
/// mengubah apa pun.
library;

import 'package:flutter/material.dart';

class AppContentWidth extends StatelessWidget {
  const AppContentWidth({super.key, required this.child, this.maxWidth = 620});

  final Widget child;

  /// Lebar maksimum konten; di bawah nilai ini konten memenuhi layar.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
