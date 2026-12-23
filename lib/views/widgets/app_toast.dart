/// Toast bawah ala prototipe: muncul sebagai overlay di atas sheet (bukan di
/// belakangnya), bisa dilengkapi aksi (mis. "Urungkan") dengan durasi panjang
/// 6 detik. Bisa ditutup manual dengan geser ke bawah (swipe), bukan tap,
/// supaya tidak tertutup tidak sengaja.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';

OverlayEntry? _current;

void showAppToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  bool long = false,
}) {
  final previous = _current;
  if (previous != null && previous.mounted) previous.remove();
  _current = null;
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) => _ToastView(
      message: message,
      actionLabel: actionLabel,
      duration: long ? const Duration(seconds: 6) : const Duration(seconds: 3),
      onAction: onAction == null
          ? null
          : () {
              _dismiss(entry);
              onAction();
            },
      onDismiss: () => _dismiss(entry),
    ),
  );
  _current = entry;
  overlay.insert(entry);
}

void _dismiss(OverlayEntry entry) {
  if (!entry.mounted) return;
  entry.remove();
  if (_current == entry) _current = null;
}

class _ToastView extends StatefulWidget {
  const _ToastView({
    required this.message,
    required this.duration,
    required this.onDismiss,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDismiss;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with TickerProviderStateMixin {
  static const _dismissThreshold = 36.0;
  static const _dismissVelocity = 300.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 180),
  )..forward();

  late final AnimationController _snapController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );

  Timer? _timer;
  double _dragDy = 0;
  double _snapStart = 0;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _snapController.addListener(() {
      if (!mounted) return;
      setState(() {
        _dragDy =
            _snapStart * (1 - Curves.easeOut.transform(_snapController.value));
      });
    });
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(widget.duration, _dismissAnimated);
  }

  Future<void> _dismissAnimated() async {
    if (_dismissing) return;
    _dismissing = true;
    _timer?.cancel();
    _timer = null;
    if (!mounted) return;
    // Pastikan mode keluar langsung tergambar sebelum animasi berjalan.
    setState(() {});
    try {
      await _controller.reverse();
    } catch (_) {
      // Controller bisa sedang dispose; abaikan.
    }
    if (!mounted) return;
    widget.onDismiss();
  }

  void _onDragStart(DragStartDetails details) {
    if (_dismissing) return;
    _timer?.cancel();
    _timer = null;
    _snapController.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_dismissing) return;
    setState(() {
      _dragDy = math.max(0, _dragDy + details.delta.dy);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_dismissing) return;
    final velocity = details.primaryVelocity ?? 0;
    if (_dragDy >= _dismissThreshold || velocity > _dismissVelocity) {
      _dismissAnimated();
      return;
    }
    if (_dragDy <= 0.5) {
      setState(() => _dragDy = 0);
      _startTimer();
      return;
    }
    _snapStart = _dragDy;
    _snapController.forward(from: 0).whenComplete(() {
      if (!mounted || _dismissing) return;
      setState(() => _dragDy = 0);
      _startTimer();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _snapController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final isDark = theme.brightness == Brightness.dark;

    // Bottom nav hanya ada di shell (route home); di layar lain (login) toast
    // cukup dekat ke tepi bawah. Di atas sheet route tetap home sehingga
    // posisinya tetap bersih di atas footer.
    final offset = Get.currentRoute == AppRoutes.home ? 78 : 24;

    return Positioned(
      left: 12,
      right: 12,
      bottom: MediaQuery.of(context).viewPadding.bottom + offset,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: _onDragStart,
        onVerticalDragUpdate: _onDragUpdate,
        onVerticalDragEnd: _onDragEnd,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final dragFade = 1 - (_dragDy / 180).clamp(0.0, 0.6);
            if (_dismissing) {
              // Kurva keluar dihitung dari progress exit (bukan membalik
              // easeOutQuart) agar langsung bergerak turun tanpa jeda awal.
              final exit = Curves.easeOutCubic.transform(1 - _controller.value);
              return Opacity(
                opacity: ((1 - exit) * dragFade).clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 80 * exit + _dragDy),
                  child: child,
                ),
              );
            }
            final t = Curves.easeOutQuart.transform(_controller.value);
            return Opacity(
              opacity: (t * dragFade).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, 16 * (1 - t) + _dragDy),
                child: child,
              ),
            );
          },
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              decoration: BoxDecoration(
                color: isDark ? palette.surface : palette.ink,
                borderRadius: BorderRadius.circular(16),
                // Border tipis + bayangan halus agar toast tetap kebaca saat
                // muncul di atas sheet yang warnanya senada.
                border: Border.all(
                  color: isDark
                      ? palette.line
                      : Colors.white.withValues(alpha: 0.10),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark ? palette.ink : Colors.white,
                      ),
                    ),
                  ),
                  if (widget.actionLabel != null)
                    TextButton(
                      onPressed: widget.onAction,
                      child: Text(
                        widget.actionLabel!,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isDark ? palette.primary : Color(0xFF5EEAD4),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
