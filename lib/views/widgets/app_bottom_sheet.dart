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
  Widget? footer,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x73020617),
    builder: (sheetContext) {
      final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: _SheetShell(
          title: title,
          subtitle: subtitle,
          footer: footer,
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
    this.footer,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? footer;

  @override
  State<_SheetShell> createState() => _SheetShellState();
}

class _SheetShellState extends State<_SheetShell> {
  double _dragOffset = 0;

  void _onDragEnd(DragEndDetails details) {
    final fast = (details.primaryVelocity ?? 0) > 700;
    if (_dragOffset > 110 || fast) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _dragOffset = 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxHeight = MediaQuery.of(context).size.height * 0.9;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        transform: Matrix4.translationValues(0, _dragOffset, 0),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (details) => setState(
                () => _dragOffset = math.max(0, _dragOffset + details.delta.dy),
              ),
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
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (widget.subtitle != null)
                                  Text(
                                    widget.subtitle!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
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
            Flexible(child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: widget.child,
            )),
            if (widget.footer != null)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: widget.footer,
              ),
          ],
        ),
      ),
    );
  }
}
