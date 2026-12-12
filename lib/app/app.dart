/// Root widget aplikasi beserta dependency global GetX.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/token_storage.dart';
import 'routes/app_pages.dart';
import 'theme/app_theme.dart';
import '../utils/constants.dart';

class SchemonApp extends StatelessWidget {
  const SchemonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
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
    Get.put<TokenStorage>(TokenStorage(), permanent: true);
    Get.put<ApiClient>(ApiClient(Get.find()), permanent: true);
    Get.put<AuthService>(
      AuthService(Get.find(), Get.find()),
      permanent: true,
    );
    Get.put<AuthController>(
      AuthController(Get.find(), Get.find(), Get.find()),
      permanent: true,
    );
  }
}
