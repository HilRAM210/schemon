/// Pembungkus dengan efek tekan seperti `.press` prototipe: sedikit mengecil
/// (0.982) dan meredup (0.92) saat disentuh.
library;

import 'package:flutter/material.dart';

import '../../utils/app_haptics.dart';

class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.982,
    this.opacity = 0.92,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Skala saat ditekan; nav item prototipe memakai 0.94.
  final double scale;
  final double opacity;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: GestureDetector(
        // Opaque: seluruh area ikut menerima tap, bukan hanya isi anaknya.
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap == null
            ? null
            : () {
                AppHaptics.tap();
                widget.onTap!();
              },
        child: AnimatedScale(
          duration: const Duration(milliseconds: 160),
          scale: _pressed ? widget.scale : 1,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: _pressed ? widget.opacity : 1,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
