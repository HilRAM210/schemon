/// Pembungkus getaran ringan (haptic) agar konsisten di seluruh aplikasi.
///
/// Memakai `HapticFeedback` sistem: otomatis tidak berbunyi bila getaran
/// sistem/HP dimatikan dan tidak membutuhkan izin VIBRATE.
library;

import 'package:flutter/services.dart';

class AppHaptics {
  /// Getar paling halus untuk penekanan kontrol pilihan (kartu, segmented,
  /// switch, chip, checkbox, tombol header).
  static void tap() => HapticFeedback.selectionClick();

  /// Aksi berhasil yang terasa, mis. bayar / catat pembayaran / hapus akun.
  static void success() => HapticFeedback.mediumImpact();

  /// Aksi destruktif selesai: hapus jadwal, riwayat dibatalkan, hapus semua.
  static void warning() => HapticFeedback.lightImpact();

  /// Validasi gagal / kesalahan input pada form.
  static void error() => HapticFeedback.lightImpact();
}
