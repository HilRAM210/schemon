/// Animasi masuk seperti `.fadeUp` prototipe: fade + geser ke atas 14px
/// dengan jeda berjenjang per indeks (maks 8 kartu, 40ms per langkah).
///
/// Ada pengaman waktu: konten tidak boleh terus tersembunyi walau animasinya
/// tidak sempat berjalan (mis. ticker tab sedang mati saat kartu dibangun).
library;

import 'dart:async';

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
  late final CurvedAnimation _animation = CurvedAnimation(
    parent: _controller,
    curve: const Cubic(0.2, 0.8, 0.2, 1),
  );
  Timer? _startTimer;
  Timer? _safetyTimer;

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: widget.index.clamp(0, 8) * 40);
    _startTimer = Timer(delay, () {
      if (mounted) _controller.forward();
    });
    // Timer tidak bergantung pada ticker, jadi nilai animasi pasti menyelesaikan
    // walau ticker sedang dimatikan (kartu dibangun di tab yang belum aktif).
    _safetyTimer = Timer(delay + const Duration(milliseconds: 1200), () {
      if (mounted && _controller.value < 1) _controller.value = 1;
    });
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _safetyTimer?.cancel();
    _controller.dispose();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _animation,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 14 * (1 - _animation.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
