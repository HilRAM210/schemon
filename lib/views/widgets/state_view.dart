/// Tampilan loading / kosong / gagal yang dipakai semua layar.
library;

import 'package:flutter/material.dart';

class StateView extends StatelessWidget {
  const StateView._({super.key, this.icon, required this.message, this.action});

  factory StateView.loading({Key? key}) =>
      StateView._(key: key, icon: null, message: 'Memuat...');

  factory StateView.error(String message, {Key? key, VoidCallback? onRetry}) =>
      StateView._(
        key: key,
        icon: Icons.error_outline,
        message: message,
        action: onRetry == null
            ? null
            : TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
      );

  factory StateView.empty(
    String message, {
    Key? key,
    IconData icon = Icons.inbox_outlined,
  }) => StateView._(key: key, icon: icon, message: message);

  final IconData? icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon == null)
              const CircularProgressIndicator()
            else
              Icon(icon, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 8), action!],
          ],
        ),
      ),
    );
  }
}
