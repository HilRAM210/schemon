/// Profil, statistik, dan setelan user untuk tab Pengaturan.
library;

import 'package:get/get.dart';

import '../models/api_error.dart';
import '../models/enums.dart';
import '../models/inputs.dart';
import '../models/user.dart';
import '../services/token_storage.dart';
import '../services/user_service.dart';
import '../app/theme/app_theme.dart';
import 'auth_controller.dart';
import 'calendar_controller.dart';
import 'dashboard_controller.dart';
import 'entries_controller.dart';
import 'notifications_controller.dart';
import 'types_controller.dart';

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
      _rememberTheme(data.user.theme);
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
    final ok = await _persist(UpdateMeRequest(theme: pref), () {
      theme.value = previous;
      Get.changeThemeMode(AppTheme.themeModeOf(previous));
    });
    if (ok) _rememberTheme(pref);
    return ok;
  }

  /// Simpan tema di perangkat agar pembukaan app berikutnya langsung tepat.
  void _rememberTheme(ThemePref pref) {
    if (Get.isRegistered<TokenStorage>()) {
      Get.find<TokenStorage>().saveTheme(pref);
    }
  }

  /// Simpan nama panggilan (kosong untuk menghapusnya).
  Future<bool> setNickname(String nickname) =>
      _persist(UpdateMeRequest(nickname: nickname), null);

  /// Simpan pengingat bawaan untuk tipe baru.
  Future<bool> setDefaultRem(List<int> rem) =>
      _persist(UpdateMeRequest(defaultRem: rem), null);

  /// Simpan zona waktu IANA (mis. `Asia/Jakarta`); dipakai jadwal kirim
  /// pengingat 07.00 waktu user.
  Future<bool> setTimezone(String tz) =>
      _persist(UpdateMeRequest(tz: tz), null);

  /// Hapus semua jadwal dan riwayat (tipe tetap tersimpan), lalu segarkan
  /// seluruh tampilan terkait. Mengembalikan pesan dari API.
  Future<String> clearAllSchedules() async {
    final message = await _service.clearData();
    await _refreshAfterDataChanged();
    return message;
  }

  Future<void> _refreshAfterDataChanged() async {
    final futures = <Future<void>>[];
    if (Get.isRegistered<EntriesController>()) {
      futures.add(Get.find<EntriesController>().load());
    }
    if (Get.isRegistered<DashboardController>()) {
      futures.add(Get.find<DashboardController>().load());
    }
    if (Get.isRegistered<CalendarController>()) {
      futures.add(Get.find<CalendarController>().load(force: true));
    }
    if (Get.isRegistered<NotificationsController>()) {
      futures.add(Get.find<NotificationsController>().load());
    }
    await Future.wait(futures);
    if (Get.isRegistered<TypesController>()) {
      await Get.find<TypesController>().refreshQuiet();
    }
  }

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
