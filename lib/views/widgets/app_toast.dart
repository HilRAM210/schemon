/// Toast di bagian bawah layar, bisa dilengkapi aksi (mis. "Urungkan").
library;

import 'package:flutter/material.dart';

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
        duration: long ? const Duration(seconds: 6) : const Duration(seconds: 3),
        action: actionLabel == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                onPressed: onAction ?? () {},
              ),
      ),
    );
}
