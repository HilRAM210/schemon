/// Profil, statistik, dan setelan user untuk tab Pengaturan.
library;

import 'package:get/get.dart';

import '../models/api_error.dart';
import '../models/enums.dart';
import '../models/inputs.dart';
import '../models/user.dart';
import '../services/user_service.dart';
import '../app/theme/app_theme.dart';
import 'auth_controller.dart';

class HomeController extends GetxController {
  HomeController(this._service);

  final UserService _service;

  final isLoading = true.obs;
  final errorMessage = RxnString();
  final theme = ThemePref.system.obs;
  final user = Rxn<User>();
  final stats = Rxn<UserStats>();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final data = await _service.fetchMe();
      user.value = data.user;
      stats.value = data.stats;
      theme.value = data.user.theme;
      Get.changeThemeMode(AppTheme.themeModeOf(theme.value));
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } finally {
      isLoading.value = false;
    }
  }

  /// Ganti tema; bila penyimpanan ke server gagal, kembalikan pilihan lama.
  Future<bool> setTheme(ThemePref pref) async {
    final previous = theme.value;
    theme.value = pref;
    Get.changeThemeMode(AppTheme.themeModeOf(pref));
    return _persist(UpdateMeRequest(theme: pref), () {
      theme.value = previous;
      Get.changeThemeMode(AppTheme.themeModeOf(previous));
    });
  }

  /// Simpan nama panggilan (kosong untuk menghapusnya).
  Future<bool> setNickname(String nickname) =>
      _persist(UpdateMeRequest(nickname: nickname), null);

  /// Simpan pengingat bawaan untuk tipe baru.
  Future<bool> setDefaultRem(List<int> rem) =>
      _persist(UpdateMeRequest(defaultRem: rem), null);

  /// Kirim perubahan ke server; [onFail] dipanggil untuk mengembalikan state
  /// lama bila gagal. Berhasil atau tidak, data user ikut diperbarui.
  Future<bool> _persist(
    UpdateMeRequest request,
    void Function()? onFail,
  ) async {
    try {
      final updated = await _service.update(request);
      user.value = updated;
      // Sapaan di Beranda memakai cache AuthController, ikut diperbarui.
      if (Get.isRegistered<AuthController>()) {
        Get.find<AuthController>().user.value = updated;
      }
      return true;
    } on ApiException catch (error) {
      onFail?.call();
      errorMessage.value = error.message;
      return false;
    } catch (_) {
      onFail?.call();
      errorMessage.value = 'Terjadi kesalahan. Coba lagi.';
      return false;
    }
  }
}
