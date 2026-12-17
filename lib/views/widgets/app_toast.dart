/// Toast bawah ala prototipe: muncul sebagai overlay di atas sheet (bukan di
/// belakangnya), bisa dilengkapi aksi (mis. "Urungkan") dengan durasi panjang
/// 6 detik.
library;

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
  _current?.remove();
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

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  )..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.duration, widget.onDismiss);
  }

  @override
  void dispose() {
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
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeOutQuart.transform(_controller.value);
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 16 * (1 - t)),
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
    );
  }
}
