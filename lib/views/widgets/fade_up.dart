/// Animasi masuk seperti `.fadeUp` prototipe: fade + geser ke atas 14px
/// dengan jeda berjenjang per indeks (maks 8 kartu, 40ms per langkah).
library;

import 'package:flutter/material.dart';

class FadeUp extends StatefulWidget {
  const FadeUp({super.key, required this.child, this.index = 0});

  final Widget child;

  /// Urutan kartu dalam daftar; dipakai untuk menghitung jeda animasi.
  final int index;

  @override
  State<FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<FadeUp> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: widget.index.clamp(0, 8) * 40);
    Future.delayed(delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animation = CurvedAnimation(
      parent: _controller,
      curve: const Cubic(0.2, 0.8, 0.2, 1),
    );
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 14 * (1 - animation.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
