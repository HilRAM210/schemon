/// Field tanggal read-only yang membuka date picker saat disentuh.
library;

import 'package:flutter/material.dart';

import '../../utils/date_helper.dart';
import 'app_text_field.dart';

class AppDateField extends StatefulWidget {
  const AppDateField({
    super.key,
    this.label,
    required this.value,
    required this.onTap,
    this.hasError = false,
    this.enabled = true,
  });

  final String? label;
  final DateTime? value;
  final VoidCallback? onTap;
  final bool hasError;
  final bool enabled;

  @override
  State<AppDateField> createState() => _AppDateFieldState();
}

class _AppDateFieldState extends State<AppDateField> {
  late final TextEditingController _controller = TextEditingController(
    text: _format(widget.value),
  );

  String _format(DateTime? value) =>
      value == null ? '' : formatShortDate(value);

  @override
  void didUpdateWidget(AppDateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.text = _format(widget.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: widget.label,
      required: true,
      controller: _controller,
      readOnly: true,
      hasError: widget.hasError,
      prefixIcon: const Icon(Icons.calendar_today_outlined, size: 17),
      onTap: widget.enabled ? widget.onTap : null,
    );
  }
}
