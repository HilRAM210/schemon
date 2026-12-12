import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/app.dart';
import 'services/db_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Buka database di awal agar skema lokal siap dipakai layar-layar berikutnya.
  await Get.put<DbService>(DbService(), permanent: true).database;

  // Registrasi handler pesan background wajib sebelum aplikasi berjalan.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  runApp(const SchemonApp());
}
