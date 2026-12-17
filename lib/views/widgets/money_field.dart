/// Input nominal besar ala prototipe: simbol mata uang di kiri, angka tebal,
/// pemisah ribuan untuk IDR, dan desimal koma untuk USD.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../models/enums.dart';
import '../../utils/amount_input.dart';

class MoneyField extends StatefulWidget {
  const MoneyField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.currency,
    required this.hasError,
    required this.onChanged,
    this.fontSize = 24,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final Currency currency;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final double fontSize;

  @override
  State<MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<MoneyField> {
  late final FocusNode _focusNode = widget.focusNode ?? FocusNode();
  late final bool _ownsFocusNode = widget.focusNode == null;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    if (_ownsFocusNode) _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final compact = widget.fontSize < 20;
    final symbolSize = compact ? 14.0 : 18.0;
    final radius = BorderRadius.circular(16);
    final borderColor = widget.hasError
        ? palette.danger.withValues(alpha: 0.7)
        : _focused
        ? palette.primary.withValues(alpha: 0.6)
        : palette.line;
    final glowColor = widget.hasError
        ? palette.danger.withValues(alpha: 0.18)
        : _focused
        ? palette.primary.withValues(alpha: 0.2)
        : null;

    // Tiga lapisan terpisah (glow, isi+clip, border): satu dekorasi yang
    // menumpuk isi + border + bayangan beranimasi rawan salah gambar di
    // Impeller sehingga isi field bocor keluar lengkungan border.
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: glowColor == null
                    ? null
                    : [BoxShadow(color: glowColor, blurRadius: 6)],
              ),
            ),
          ),
        ),
        ClipRRect(
          borderRadius: radius,
          child: Container(
            color: palette.base,
            child: Row(
              children: [
                SizedBox(
                  width: compact ? 40 : 48,
                  child: Text(
                    widget.currency == Currency.idr ? 'Rp' : r'$',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: symbolSize,
                      fontWeight: FontWeight.w700,
                      color: palette.sub,
                    ),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    onChanged: widget.onChanged,
                    keyboardType: widget.currency == Currency.idr
                        ? TextInputType.number
                        : const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      widget.currency == Currency.idr
                          ? ThousandsInputFormatter()
                          : DecimalInputFormatter(),
                    ],
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w800,
                      color: palette.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: TextStyle(
                        fontSize: widget.fontSize,
                        fontWeight: FontWeight.w800,
                        color: palette.sub.withValues(alpha: 0.4),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: compact ? 8 : 12,
                        vertical: compact ? 10 : 12,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: borderColor),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
