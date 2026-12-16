/// Toast di bagian bawah layar, bisa dilengkapi aksi (mis. "Urungkan"),
/// serta toast overlay di atas layar untuk pesan saat sheet masih terbuka.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

void showAppToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  bool long = false,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: long
            ? const Duration(seconds: 6)
            : const Duration(seconds: 3),
        action: actionLabel == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
      ),
    );
}

OverlayEntry? _topToastEntry;

void _hideTopToast() {
  final entry = _topToastEntry;
  _topToastEntry = null;
  entry?.remove();
}

/// Toast di tepi atas layar lewat overlay agar tidak tertutup bottom sheet.
void showAppTopToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  bool long = false,
  bool error = false,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _hideTopToast();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _TopToast(
      message: message,
      actionLabel: actionLabel,
      error: error,
      onAction: onAction == null
          ? null
          : () {
              _hideTopToast();
              onAction();
            },
      onDismiss: () {
        if (identical(_topToastEntry, entry)) _hideTopToast();
      },
      duration: Duration(seconds: long ? 6 : 3),
    ),
  );
  _topToastEntry = entry;
  overlay.insert(entry);
}

class _TopToast extends StatefulWidget {
  const _TopToast({
    required this.message,
    required this.duration,
    required this.onDismiss,
    this.actionLabel,
    this.onAction,
    this.error = false,
  });

  final String message;
  final Duration duration;
  final VoidCallback onDismiss;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool error;

  @override
  State<_TopToast> createState() => _TopToastState();
}

class _TopToastState extends State<_TopToast> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, widget.onDismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark ? palette.surface : palette.ink;
    final foreground = isDark ? palette.ink : Colors.white;

    return Positioned(
      top: MediaQuery.of(context).padding.top + 12,
      left: 16,
      right: 16,
      child: Material(
        color: background,
        elevation: 8,
        shadowColor: const Color(0x3D020617),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
          child: Row(
            children: [
              Icon(
                widget.error ? Icons.error_outline : Icons.check_circle_outline,
                size: 18,
                color: widget.error
                    ? palette.danger
                    : isDark
                    ? palette.primary
                    : const Color(0xFF5EEAD4),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
              ),
              if (widget.actionLabel != null)
                TextButton(
                  onPressed: widget.onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: isDark
                        ? palette.primary
                        : const Color(0xFF5EEAD4),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(widget.actionLabel!),
                ),
              IconButton(
                tooltip: 'Tutup',
                onPressed: widget.onDismiss,
                icon: Icon(Icons.close, size: 16, color: foreground),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
