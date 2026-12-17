/// Penanganan tap notifikasi (FCM/lokal) dan tautan `schemon://entry/<id>`:
/// arahkan ke Detail Jadwal untuk notifikasi ber-`entryId`, atau ke tab
/// Jadwal filter "Terlambat" untuk ringkasan keterlambatan tanpa jadwal.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/entries_controller.dart';
import '../controllers/notifications_controller.dart';
import '../controllers/shell_controller.dart';
import '../models/api_error.dart';
import 'routes/app_routes.dart';
import '../views/entries/entry_detail_sheet.dart';
import '../views/widgets/app_toast.dart';

/// Uraian tautan `schemon://entry/<id>` menjadi `(kind, entryId)`:
/// `schemon://entry/<id>` membuka jadwal, `schemon://entry` jadi ringkasan
/// keterlambatan. `null` bila tautan bukan milik Schemon.
(String, String?)? parseDeepLink(String link) {
  final uri = Uri.tryParse(link);
  if (uri == null || uri.scheme != 'schemon' || uri.host != 'entry') {
    return null;
  }
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isEmpty) return ('overdue_digest', null);
  return ('reminder', segments.first);
}

/// Tujuan tap notifikasi: buka Detail Jadwal, atau pindah ke tab Jadwal
/// filter "Terlambat" untuk `overdue_digest` tanpa jadwal.
Future<void> handleNotificationTap(String kind, String? entryId) async {
  final auth = Get.find<AuthController>();

  // Cold start dari notifikasi: tunggu pemeriksaan sesi di splash selesai.
  if (auth.status.value == AuthStatus.checking) {
    final ready = Completer<void>();
    final worker = ever<AuthStatus>(auth.status, (status) {
      if (status != AuthStatus.checking && !ready.isCompleted) {
        ready.complete();
      }
    });
    await ready.future;
    worker.dispose();
  }
  if (auth.status.value != AuthStatus.authenticated) return;

  // Tunggu splash selesai berpindah halaman.
  var guard = 0;
  while (Get.currentRoute == AppRoutes.splash && guard++ < 40) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  if (Get.currentRoute != AppRoutes.home) {
    await Get.offAllNamed(AppRoutes.home);
  }
  await WidgetsBinding.instance.endOfFrame;
  if (!Get.isRegistered<EntriesController>()) return;

  // Antrian & badge ikut disegarkan saat notifikasi dibuka.
  if (Get.isRegistered<NotificationsController>()) {
    unawaited(Get.find<NotificationsController>().load());
  }

  if (entryId != null) {
    await _openEntry(entryId);
  } else if (kind == 'overdue_digest') {
    _openOverdue();
  }
}

Future<void> _openEntry(String entryId) async {
  final entries = Get.find<EntriesController>();
  try {
    final entry = await entries.fetchEntry(entryId);
    final context = _hostContext();
    if (context == null || !context.mounted) return;
    await showEntryDetailSheet(context, controller: entries, entry: entry);
  } on ApiException catch (error) {
    final context = _hostContext();
    if (context != null && context.mounted) {
      showAppToast(context, error.message, long: true);
    }
  } catch (_) {
    final context = _hostContext();
    if (context != null && context.mounted) {
      showAppToast(context, 'Terjadi kesalahan. Coba lagi.', long: true);
    }
  }
}

void _openOverdue() {
  if (Get.isRegistered<ShellController>()) {
    Get.find<ShellController>().selectTab(1);
  }
  Get.find<EntriesController>().applyFilterPreset(
    status: 'overdue',
    direction: 'all',
  );
}

BuildContext? _hostContext() {
  if (!Get.isRegistered<ShellController>()) return null;
  final context = Get.find<ShellController>().hostContext;
  if (context == null || !context.mounted) return null;
  return context;
}
