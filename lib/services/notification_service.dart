/// Layanan push notification (FCM) dan render notifikasi saat foreground.
///
/// FCM adalah satu-satunya sumber pengingat (server mengirim terbatch 07:00
/// sesuai zona waktu user), sehingga di sini tidak ada penjadwalan apa pun.
/// `flutter_local_notifications` hanya dipakai untuk menampilkan pesan ketika
/// aplikasi berada di foreground (sistem tidak menampilkannya sendiri) dan
/// memicu banner in-app.
///
/// Registrasi device memakai FID (Firebase Installation ID) lewat
/// `register()`/`onRegistered`, pengganti registration token lama yang sudah
/// deprecated. FID dikirim ke `POST /v1/me/devices` sebagai `token` dengan
/// `kind: fid`, dan dipakai server sebagai target `messages.send`.
library;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/api_error.dart';
import '../models/inputs.dart';
import '../utils/constants.dart';
import 'user_service.dart';

/// Callback tap notifikasi: [kind] (`reminder`, `auto_recorded`,
/// `overdue_digest`) dan [entryId] (bisa `null` untuk digest).
typedef NotificationTapHandler = void Function(String kind, String? entryId);

const AndroidNotificationChannel _channel = AndroidNotificationChannel(
  'schemon_reminders',
  'Pengingat',
  description: 'Pengingat jatuh tempo dan catatan otomatis dari Schemon.',
  importance: Importance.high,
);

/// Handler pesan saat aplikasi mati. Pesan `notification` ditampilkan sistem
/// secara otomatis; cukup pastikan Firebase siap untuk pesan `data`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) await Firebase.initializeApp();
}

class NotificationService {
  NotificationService(this._userService);

  final UserService _userService;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  /// Dipanggil untuk banner in-app saat pesan tampil di foreground beserta
  /// tujuan deep-link-nya (`kind`, `entryId`).
  void Function(String message, String kind, String? entryId)?
  onForegroundMessage;

  /// Status sesi; menentukan apakah device perlu didaftarkan/dihapus.
  bool Function()? hasSession;

  NotificationTapHandler? _onTap;
  (String, String?)? _pendingTap;
  String? _lastFid;
  bool _available = false;
  bool _initialized = false;

  /// Dipanggil saat notifikasi disentuh. Tap yang terjadi sebelum handler
  /// dipasang akan diantrekan lalu diproses begitu handler tersedia.
  set onTap(NotificationTapHandler? handler) {
    _onTap = handler;
    final pending = _pendingTap;
    if (handler != null && pending != null) {
      _pendingTap = null;
      handler(pending.$1, pending.$2);
    }
  }

  NotificationTapHandler? get onTap => _onTap;

  /// Siapkan FCM dan notifikasi lokal. Aman dipanggil berulang.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    // Tanpa google-services.json Firebase tidak bisa dimulai, jadi nonaktifkan
    // layanan dengan tenang: aplikasi tetap dipakai tanpa push notification.
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      _available = true;
    } catch (e) {
      debugPrint('[notifikasi] Firebase gagal dimulai, push nonaktif: $e');
      return;
    }

    try {
      await FirebaseMessaging.instance.requestPermission();

      const initSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _local.initialize(
        settings: const InitializationSettings(android: initSettings),
        onDidReceiveNotificationResponse: _onLocalNotificationTap,
      );
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channel);

      FirebaseMessaging.onMessage.listen(_onForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen((m) => _handleTap(m.data));
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _handleTap(initial.data);

      // onRegistered terpicu saat startup/sinkron rutin dan saat FID berganti,
      // jadi cukup teruskan setiap event ke server agar daftar device selalu
      // segar (aman dipanggil berulang, endpoint bersifat idempoten).
      FirebaseMessaging.instance.onRegistered.listen((fid) async {
        _lastFid = fid;
        if (hasSession?.call() ?? false) await _registerDevice(fid);
      });
      debugPrint('[notifikasi] FCM siap menerima pesan.');
    } catch (e) {
      debugPrint('[notifikasi] Inisialisasi notifikasi gagal: $e');
    }
  }

  /// Minta FCM memicu onRegistered; dipanggil setelah login berhasil.
  Future<void> registerCurrentDevice() async {
    // Self-healing: pastikan layanan sudah siap walau init belum sempat jalan.
    await init();
    if (!_available) return;
    try {
      await FirebaseMessaging.instance.register();
    } catch (e) {
      debugPrint('[notifikasi] Registrasi FCM gagal: $e');
    }
  }

  /// Cabut pendaftaran perangkat di server lalu di FCM, dipanggil sebelum
  /// logout. FID terakhir dipakai bila event onRegistered belum sempat datang.
  Future<void> unregisterCurrentDevice() async {
    if (!_available) return;
    try {
      final fid = _lastFid;
      if (fid != null) await _userService.unregisterDevice(fid);
      await FirebaseMessaging.instance.unregister();
    } catch (e) {
      // Token yang terlanjur tercatat dibersihkan server saat sesi berakhir.
      debugPrint('[notifikasi] Cabut device gagal: $e');
    }
    _lastFid = null;
  }

  Future<void> _registerDevice(String fid) async {
    try {
      await _userService.registerDevice(
        RegisterDeviceRequest(token: fid, kind: 'fid'),
      );
      debugPrint('[notifikasi] Device terdaftar ke server (FID: $fid)');
    } on ApiException catch (e) {
      debugPrint('[notifikasi] Upload device gagal: ${e.message}');
    }
  }

  void _onForegroundMessage(RemoteMessage message) {
    final body = message.notification?.body ?? '';
    final title = message.notification?.title ?? kAppName;
    final kind = message.data['kind']?.toString() ?? 'reminder';
    final rawEntry = message.data['entryId']?.toString();
    final entryId = (rawEntry == null || rawEntry.isEmpty) ? null : rawEntry;

    // Sistem tidak menampilkan tray notifikasi saat foreground, jadi tampilkan
    // sendiri lewat notifikasi lokal, lalu banner in-app.
    _local.show(
      id: message.hashCode,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: _payloadOf(message.data),
    );
    if (body.isNotEmpty) onForegroundMessage?.call(body, kind, entryId);
  }

  void _onLocalNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;
    final parts = payload.split('|');
    final entryId = parts.length > 1 && parts[1].isNotEmpty ? parts[1] : null;
    onTap?.call(parts.first, entryId);
  }

  void _handleTap(Map<String, dynamic> data) {
    final kind = data['kind']?.toString() ?? 'reminder';
    final entryId = data['entryId']?.toString();
    if (_onTap == null) {
      _pendingTap = (kind, entryId);
      return;
    }
    _onTap?.call(kind, entryId);
  }

  String _payloadOf(Map<String, dynamic> data) =>
      '${data['kind'] ?? 'reminder'}|${data['entryId'] ?? ''}';
}
