/// Root widget aplikasi beserta dependency global GetX.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../services/api_client.dart';
import '../services/db_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/token_storage.dart';
import '../services/user_service.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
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
    Get.put<ApiClient>(
      ApiClient(Get.find(), cache: Get.find<DbService>()),
      permanent: true,
    );
    Get.put<AuthService>(AuthService(Get.find(), Get.find()), permanent: true);
    Get.put<UserService>(UserService(Get.find()), permanent: true);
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
    notifications.onForegroundMessage = (message) {
      final context = Get.context;
      if (context != null) showAppBanner(context, message: message);
    };
    // Rute detail jadwal (schemon://entry/<entryId>) menyusul di fase 2;
    // sementara semua tap notifikasi diarahkan ke beranda.
    notifications.onTap = (kind, entryId) => Get.offAllNamed(AppRoutes.home);
  }
}
