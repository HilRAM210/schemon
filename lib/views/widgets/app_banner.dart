/// Banner pengingat ala notifikasi sistem: muncul di atas layar, hilang
/// otomatis setelah 7 detik atau saat disentuh/ditutup.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../utils/app_icons.dart';
import '../../utils/constants.dart';

void showAppBanner(
  BuildContext context, {
  required String message,
  String? title,
  VoidCallback? onTap,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _BannerView(
      entry: entry,
      title: title ?? kAppName.toUpperCase(),
      message: message,
      onTap: onTap,
    ),
  );
  overlay.insert(entry);
}

class _BannerView extends StatefulWidget {
  const _BannerView({
    required this.entry,
    required this.title,
    required this.message,
    this.onTap,
  });

  final OverlayEntry entry;
  final String title;
  final String message;
  final VoidCallback? onTap;

  @override
  State<_BannerView> createState() => _BannerViewState();
}

class _BannerViewState extends State<_BannerView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..forward();

  bool _closed = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 7), _dismiss);
  }

  Future<void> _dismiss() async {
    if (_closed || !mounted) return;
    _closed = true;
    await _controller.reverse();
    widget.entry.remove();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final top = MediaQuery.of(context).padding.top + 12;

    return Positioned(
      top: top,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, -1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut)),
        child: Material(
          color: theme.colorScheme.surface.withValues(alpha: 0.97),
          elevation: 6,
          shadowColor: const Color(0x3D020617),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              widget.onTap?.call();
              _dismiss();
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: AppColors.brandGradient,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.event_note_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _dismiss,
                    icon: const Icon(AppIcons.close, size: 18),
                    visualDensity: VisualDensity.compact,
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
