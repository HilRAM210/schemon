/// State navigasi shell utama: tab aktif yang bisa diubah dari luar (mis.
/// tap notifikasi) dan konteks shell untuk menampilkan sheet/banner/toast
/// dari handler global.
library;

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

class ShellController extends GetxController {
  final tabIndex = 0.obs;

  /// Konteks halaman shell (berada di bawah Navigator/Overlay) dipakai
  /// handler deep-link untuk membuka sheet, banner, atau toast.
  BuildContext? hostContext;

  void selectTab(int index) {
    if (tabIndex.value != index) tabIndex.value = index;
  }
}
