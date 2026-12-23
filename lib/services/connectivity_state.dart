/// Status koneksi ringan berdasarkan hasil request API terakhir.
///
/// `true` = request terakhir gagal karena jaringan (mode offline); `false` =
/// koneksi kembali normal. Belum memakai plugin konektivitas; dipakai untuk
/// pesan offline dan indikator sederhana.
library;

import 'package:get/get.dart';

class ConnectivityState extends GetxController {
  final isOffline = false.obs;

  void reportOnline() {
    if (isOffline.value) isOffline.value = false;
  }

  void reportOffline() {
    if (!isOffline.value) isOffline.value = true;
  }
}
