/// Bottom sheet konsisten: handle, judul, konten, footer lengket, dan
/// drag-to-dismiss.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Menampilkan sheet dengan judul opsional dan footer yang tetap di bawah.
///
/// Konten dari [builder] sebaiknya scrollable (mis. `ListView` atau `Column`
/// dengan `shrinkWrap`). Geser handle ke bawah lebih dari 110 px, atau
/// dengan cepat, akan menutup sheet.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  String? subtitle,
  Widget? subtitleWidget,
  Widget? footer,
  Widget? headerAction,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x73020617),
    builder: (sheetContext) {
      final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
      // Di layar lebar sheet dibatasi dan di-tengah-kan lewat padding samping
      // supaya shrink-wrap sheet tetap utuh.
      final screenWidth = MediaQuery.of(sheetContext).size.width;
      final side = ((screenWidth - 620) / 2)
          .clamp(0.0, double.infinity)
          .toDouble();
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset, left: side, right: side),
        child: _SheetShell(
          title: title,
          subtitle: subtitle,
          subtitleWidget: subtitleWidget,
          footer: footer,
          headerAction: headerAction,
          child: builder(sheetContext),
        ),
      );
    },
  );
}

class _SheetShell extends StatefulWidget {
  const _SheetShell({
    required this.child,
    this.title,
    this.subtitle,
    this.subtitleWidget,
    this.footer,
    this.headerAction,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? footer;

  /// Aksi kecil di baris judul, tepat di kiri tombol tutup (mis. "Bersihkan
  /// semua" pada sheet pengingat).
  final Widget? headerAction;

  @override
  State<_SheetShell> createState() => _SheetShellState();
}

class _SheetShellState extends State<_SheetShell>
    with SingleTickerProviderStateMixin {
  /// Offset drag diubah lewat notifier agar tiap frame tidak me-rebuild
  /// seluruh isi sheet (form bisa sangat besar).
  final ValueNotifier<double> _dragOffset = ValueNotifier(0);
  late final AnimationController _snap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  Animation<double>? _snapTween;

  void _onDragUpdate(DragUpdateDetails details) {
    _dragOffset.value = math.max(0, _dragOffset.value + details.delta.dy);
  }

  void _onDragEnd(DragEndDetails details) {
    final fast = (details.primaryVelocity ?? 0) > 700;
    if (_dragOffset.value > 110 || fast) {
      Navigator.of(context).pop();
      return;
    }
    _snapTween = Tween<double>(
      begin: _dragOffset.value,
      end: 0,
    ).animate(CurvedAnimation(parent: _snap, curve: Curves.easeOut));
    _snap.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    _snap.addListener(() {
      final tween = _snapTween;
      if (tween != null) _dragOffset.value = tween.value;
    });
  }

  @override
  void dispose() {
    _snap.dispose();
    _dragOffset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    // Ruang yang benar-benar tersedia di atas keyboard. Sisakan jarak atas
    // untuk status bar + header aplikasi (60dp) + napas 8dp agar sheet tidak
    // mentok ke y=0 dan menutupi header saat keyboard terbuka.
    final available = math.max(
      0.0,
      media.size.height - media.viewInsets.bottom,
    );
    final headerGap = math.min(
      media.viewPadding.top + 60 + 8,
      available * 0.35,
    );
    final maxHeight = math.max(
      0.0,
      math.min(available - headerGap, available * 0.9),
    );

    return ValueListenableBuilder<double>(
      valueListenable: _dragOffset,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          ),
          // Permukaan sheet tetap mengisi sampai tepi bawah, tetapi isi dan
          // footer dijauhkan dari navigation bar sistem (mis. 3-button nav).
          // Saat keyboard muncul padding bawah MediaQuery menjadi 0 sehingga
          // tidak dobel dengan padding viewInsets di luar.
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: _onDragUpdate,
                  onVerticalDragEnd: _onDragEnd,
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      if (widget.title != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.title!,
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.3,
                                          ),
                                    ),
                                    if (widget.subtitleWidget != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: widget.subtitleWidget!,
                                      )
                                    else if (widget.subtitle != null)
                                      Text(
                                        widget.subtitle!,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              fontSize: 12.5,
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              if (widget.headerAction != null) ...[
                                widget.headerAction!,
                                const SizedBox(width: 2),
                              ],
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: widget.child,
                  ),
                ),
                if (widget.footer != null)
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    child: widget.footer,
                  ),
              ],
            ),
          ),
        ),
      ),
      builder: (context, dy, child) =>
          Transform.translate(offset: Offset(0, dy), child: child),
    );
  }
}
