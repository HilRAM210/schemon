/// Jembatan deep-link `schemon://entry/<id>` dari Android (MethodChannel
/// `schemon/deeplink`): tautan saat app dibuka dan saat app sudah berjalan.
library;

import 'package:flutter/services.dart';

class DeepLinkService {
  static const _channel = MethodChannel('schemon/deeplink');

  /// Dengarkan tautan masuk; [onLink] menerima URI mentah `schemon://...`.
  Future<void> listen(void Function(String link) onLink) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onLink' && call.arguments is String) {
        onLink(call.arguments as String);
      }
    });
    try {
      final initial = await _channel.invokeMethod<String>('getInitialLink');
      if (initial != null && initial.isNotEmpty) onLink(initial);
    } on MissingPluginException {
      // Platform tanpa channel ini (mis. test/desktop): abaikan.
    } on PlatformException {
      // Tautan awal opsional; jangan ganggu startup.
    }
  }
}
