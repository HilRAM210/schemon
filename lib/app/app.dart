/// Root widget aplikasi beserta dependency global GetX.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/notifications_controller.dart';
import '../controllers/shell_controller.dart';
import '../services/api_client.dart';
import '../services/db_service.dart';
import '../services/auth_service.dart';
import '../services/connectivity_state.dart';
import '../services/deep_link_service.dart';
import '../services/notification_service.dart';
import '../services/offline_store.dart';
import '../services/token_storage.dart';
import '../services/user_service.dart';
import 'notification_deep_link.dart';
import 'routes/app_pages.dart';
import 'theme/app_theme.dart';
import '../utils/constants.dart';
import '../views/widgets/app_banner.dart';

class SchemonApp extends StatelessWidget {
  const SchemonApp({super.key, this.initialThemeMode = ThemeMode.system});

  /// Tema tersimpan di perangkat, dipakai sebelum data user dimuat.
  final ThemeMode initialThemeMode;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: initialThemeMode,
      // Tap di luar input (termasuk di latar sheet) menutup keyboard dan
      // batasi pembesaran teks sistem agar tata letak tetap utuh di layar
      // sempit.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: 1.0,
        maxScaleFactor: 1.3,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: child,
        ),
      ),
      initialBinding: InitialBinding(),
      initialRoute: AppPages.initial,
      getPages: AppPages.pages,
    );
  }
}

/// Registrasi service & controller yang dipakai lintas layar.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<TokenStorage>()) {
      Get.put<TokenStorage>(TokenStorage(), permanent: true);
    }
    final connectivity = Get.put<ConnectivityState>(
      ConnectivityState(),
      permanent: true,
    );
    Get.put<ApiClient>(
      ApiClient(
        Get.find(),
        cache: Get.find<DbService>(),
        onConnectivityChanged: (online) =>
            online ? connectivity.reportOnline() : connectivity.reportOffline(),
      ),
      permanent: true,
    );
    Get.put<AuthService>(AuthService(Get.find(), Get.find()), permanent: true);
    Get.put<UserService>(UserService(Get.find()), permanent: true);
    Get.put<OfflineStore>(SqliteOfflineStore(Get.find()), permanent: true);
    Get.put<NotificationService>(
      NotificationService(Get.find()),
      permanent: true,
    );
    Get.put<AuthController>(
      AuthController(Get.find(), Get.find(), Get.find(), Get.find()),
      permanent: true,
    );

    final notifications = Get.find<NotificationService>();
    notifications.hasSession = () =>
        Get.find<AuthController>().status.value == AuthStatus.authenticated;
    notifications.onForegroundMessage = (message, kind, entryId) {
      final host = Get.isRegistered<ShellController>()
          ? Get.find<ShellController>().hostContext
          : null;
      if (host != null && host.mounted) {
        showAppBanner(
          host,
          message: message,
          onTap: () => handleNotificationTap(kind, entryId),
        );
      }
      // Push masuk (batch, otomatis, atau pengingat langsung) menambah antrian
      // di server: segarkan badge & daftar tanpa menunggu buka sheet.
      if (Get.isRegistered<NotificationsController>()) {
        unawaited(Get.find<NotificationsController>().load());
      }
    };
    // Tap notifikasi membuka Detail Jadwal; ringkasan keterlambatan tanpa
    // jadwal pindah ke tab Jadwal filter "Terlambat".
    notifications.onTap = handleNotificationTap;

    // Tautan schemon://entry/<id> dari luar (intent Android).
    unawaited(
      DeepLinkService().listen((link) {
        final target = parseDeepLink(link);
        if (target != null) handleNotificationTap(target.$1, target.$2);
      }),
    );
  }
}
