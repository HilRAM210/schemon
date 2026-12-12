import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/app.dart';
import 'services/db_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Buka database di awal agar skema lokal siap dipakai layar-layar berikutnya.
  await Get.put<DbService>(DbService(), permanent: true).database;

  runApp(const SchemonApp());
}
