/// Splash: menentukan tujuan awal (beranda / login) berdasarkan sesi tersimpan.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../services/notification_service.dart';
import '../../utils/constants.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  final AuthController _auth = Get.find();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    // FCM harus siap lebih dulu agar pendaftaran device setelah login tidak
    // terlewat.
    await Get.find<NotificationService>().init();
    await _auth.checkSession();
    final route = _auth.status.value == AuthStatus.authenticated
        ? AppRoutes.home
        : AppRoutes.login;
    Get.offAllNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                gradient: AppColors.brandGradient,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.event_note_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              kAppName,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
