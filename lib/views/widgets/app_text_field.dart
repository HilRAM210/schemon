/// Field teks berlabel dengan tanda wajib, pesan error, dan animasi shake
/// saat validasi gagal (naikkan [shakeKey] untuk memicunya).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.label,
    this.controller,
    this.hintText,
    this.errorText,
    this.required = false,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.prefixText,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.textInputAction,
    this.inputFormatters,
    this.shakeKey,
  });

  final String? label;
  final TextEditingController? controller;
  final String? hintText;
  final String? errorText;

  /// Tandai field wajib dengan bintang merah.
  final bool required;
  final TextInputType? keyboardType;
  final int? maxLines;
  final int? maxLength;
  final String? prefixText;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;

  /// Ubah nilainya untuk memicu animasi shake (mis. saat submit ditolak).
  final int? shakeKey;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeKey != null && widget.shakeKey != oldWidget.shakeKey) {
      _shakeController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Row(
            children: [
              Text(
                widget.label!,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (widget.required)
                Text(
                  ' *',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        AnimatedBuilder(
          animation: _shakeController,
          builder: (context, child) {
            final dx =
                math.sin(_shakeController.value * math.pi * 6) *
                (1 - _shakeController.value) *
                8;
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: TextField(
            controller: widget.controller,
            keyboardType: widget.keyboardType,
            inputFormatters: widget.inputFormatters,
            maxLines: widget.maxLines,
            maxLength: widget.maxLength,
            readOnly: widget.readOnly,
            onTap: widget.onTap,
            onChanged: widget.onChanged,
            textInputAction: widget.textInputAction,
            decoration: InputDecoration(
              hintText: widget.hintText,
              errorText: widget.errorText,
              prefixText: widget.prefixText,
            ),
          ),
        ),
      ],
    );
  }
}
