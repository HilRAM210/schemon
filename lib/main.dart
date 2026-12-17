import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/app.dart';
import 'app/theme/app_theme.dart';
import 'models/enums.dart';
import 'services/db_service.dart';
import 'services/notification_service.dart';
import 'services/token_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Buka database di awal agar skema lokal siap dipakai layar-layar berikutnya.
  await Get.put<DbService>(DbService(), permanent: true).database;

  // Baca tema tersimpan sebelum frame pertama agar tidak berkedip tema terang.
  final storage = TokenStorage();
  final savedTheme = await storage.readTheme();
  Get.put<TokenStorage>(storage, permanent: true);

  // Registrasi handler pesan background wajib sebelum aplikasi berjalan.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  runApp(
    SchemonApp(
      initialThemeMode: AppTheme.themeModeOf(savedTheme ?? ThemePref.system),
    ),
  );
}
