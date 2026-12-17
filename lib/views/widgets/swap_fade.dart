/// Pergantian isi dengan fade: konten lama memudar keluar, konten baru memudar
/// masuk. Berurutan (bukan crossfade) agar cukup satu ScrollView yang hidup
/// sehingga controller gulir tidak pernah terpasang ganda.
library;

import 'package:flutter/material.dart';

class SwapFade extends StatefulWidget {
  const SwapFade({
    super.key,
    required this.tag,
    required this.epoch,
    required this.child,
  });

  /// Jenis isi (mis. 'list', 'loading', 'error', 'empty'). Pergantian tag
  /// memicu fade walau [epoch] tidak berubah.
  final String tag;

  /// Naik saat data baru tiba akibat ganti filter/pencarian.
  final int epoch;

  final Widget child;

  @override
  State<SwapFade> createState() => _SwapFadeState();
}

class _SwapFadeState extends State<SwapFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 110),
  )..addStatusListener(_onStatus);

  /// 1 = tampil penuh, 0 = memudar total; dipakai untuk kedua arah animasi.
  late final Animation<double> _opacity = _controller.drive(
    Tween<double>(begin: 1, end: 0),
  );

  late Widget _shown = widget.child;
  late String _tag = widget.tag;
  late int _epoch = widget.epoch;
  Widget? _incoming;

  @override
  void didUpdateWidget(SwapFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_incoming != null) {
      // Masih dalam transisi; cukup perbarui target gantian terbaru.
      _incoming = widget.child;
      _tag = widget.tag;
      _epoch = widget.epoch;
      return;
    }
    if (widget.tag == _tag && widget.epoch == _epoch) {
      _shown = widget.child;
      return;
    }
    _tag = widget.tag;
    _epoch = widget.epoch;
    _incoming = widget.child;
    // Konten lama memudar keluar lebih dulu; gantian terjadi saat animasi
    // selesai. Bila animasi berjalan, diteruskan dari posisi saat ini supaya
    // perubahan beruntun tidak melompat.
    _controller.forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _incoming == null) return;
    setState(() {
      _shown = _incoming!;
      _incoming = null;
    });
    _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _opacity, child: _shown);
  }
}
