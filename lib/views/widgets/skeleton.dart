/// Placeholder loading berbentuk skeleton dengan efek shimmer.
///
/// Preset di file ini sudah membungkus dirinya dengan efek [Skeleton]. Untuk
/// bentuk custom, susun [SkeletonBox]/[SkeletonLine]/[SkeletonCircle] lalu
/// bungkus dengan [Skeleton].
library;

import 'package:flutter/material.dart';

Color _baseColor(BuildContext context) =>
    Theme.of(context).colorScheme.surfaceContainerHighest;

Color _highlightColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF475569)
        : const Color(0xFFF1F5F9);

/// Efek sapuan cahaya (shimmer) untuk semua placeholder loading.
///
/// Animasi otomatis mati bila perangkat mengaktifkan pengurangan animasi.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});

  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _configured = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_configured) {
      _configured = true;
      if (!MediaQuery.disableAnimationsOf(context)) _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = _baseColor(context);
    final highlight = _highlightColor(context);

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final p = -0.5 + 1.5 * _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [base, highlight, base],
            stops: [
              (p - 0.35).clamp(0.0, 1.0),
              p.clamp(0.0, 1.0),
              (p + 0.35).clamp(0.0, 1.0),
            ],
          ).createShader(bounds),
          child: child!,
        );
      },
    );
  }
}

/// Kotak skeleton dengan radius bebas.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 12,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: _baseColor(context),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Baris teks skeleton; [widthFactor] mengatur lebar relatif terhadap induk.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({super.key, this.width, this.widthFactor, this.height = 12});

  final double? width;

  /// Lebar relatif (0..1); mengalahkan [width] bila terisi.
  final double? widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final box = SkeletonBox(
      width: widthFactor == null ? (width ?? double.infinity) : null,
      height: height,
      radius: height / 2,
    );
    if (widthFactor == null) return box;
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: box,
    );
  }
}

/// Lingkaran skeleton, mis. untuk avatar.
class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({super.key, this.size = 52});

  final double size;

  @override
  Widget build(BuildContext context) =>
      SkeletonBox(width: size, height: size, radius: size / 2);
}

/// Placeholder kartu profil (avatar + nama + email).
class SkeletonProfileCard extends StatelessWidget {
  const SkeletonProfileCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const SkeletonCircle(size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonLine(widthFactor: 0.55, height: 16),
                    SizedBox(height: 8),
                    SkeletonLine(widthFactor: 0.35, height: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder kartu statistik (3 kolom angka).
class SkeletonStatsCard extends StatelessWidget {
  const SkeletonStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                Expanded(
                  child: Column(
                    children: const [
                      SkeletonLine(widthFactor: 0.4, height: 20),
                      SizedBox(height: 8),
                      SkeletonLine(widthFactor: 0.6, height: 10),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder kartu jadwal (icon tipe + nama + chip status + nominal).
class SkeletonEntryCard extends StatelessWidget {
  const SkeletonEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const SkeletonBox(width: 44, height: 44, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonLine(widthFactor: 0.7, height: 14),
                    SizedBox(height: 8),
                    SkeletonLine(widthFactor: 0.45, height: 10),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: const [
                  SkeletonLine(width: 90, height: 14),
                  SizedBox(height: 8),
                  SkeletonBox(width: 64, height: 20, radius: 999),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder kartu tipe jadwal (icon + nama + switch).
class SkeletonTypeCard extends StatelessWidget {
  const SkeletonTypeCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const SkeletonBox(width: 44, height: 44, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonLine(widthFactor: 0.4, height: 14),
                    SizedBox(height: 8),
                    SkeletonLine(widthFactor: 0.25, height: 10),
                  ],
                ),
              ),
              const SkeletonBox(width: 44, height: 26, radius: 999),
            ],
          ),
        ),
      ),
    );
  }
}
