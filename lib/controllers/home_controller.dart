/// Profil, statistik, dan setelan user untuk tab Pengaturan.
library;

import 'package:get/get.dart';

import '../models/api_error.dart';
import '../models/enums.dart';
import '../models/inputs.dart';
import '../models/user.dart';
import '../services/offline_store.dart';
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
  HomeController(this._service, {this.offlineStore});

  static const _profileResource = 'profile';
  static const _profileId = 'me';
  static const offlineWriteMessage =
      'Perlu koneksi internet untuk mengubah pengaturan ini.';

  final UserService _service;
  final OfflineStore? offlineStore;

  final isLoading = true.obs;
  final errorMessage = RxnString();
  final theme = ThemePref.system.obs;

  /// `true` bila tema lokal belum tersinkron ke server (ganti saat offline).
  final themePending = false.obs;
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
    // Profil dari sesi tersimpan langsung tersedia agar offline tidak error.
    if (user.value == null && Get.isRegistered<AuthController>()) {
      user.value = Get.find<AuthController>().user.value;
    }
    // Tema pending dikirim dulu sebelum membaca ulang profil server.
    await _syncPendingTheme();
    try {
      final data = await _service.fetchMe();
      user.value = data.user;
      stats.value = data.stats;
      if (!themePending.value) {
        theme.value = data.user.theme;
        Get.changeThemeMode(AppTheme.themeModeOf(theme.value));
        _rememberTheme(data.user.theme);
      } else {
        // Pending tema menang atas nilai server sampai berhasil tersinkron.
        user.value = data.user;
      }
      await _saveProfileSnapshot(data);
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        await _restoreOfflineProfile();
      } else {
        errorMessage.value = e.message;
      }
    } catch (_) {
      errorMessage.value = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      isLoading.value = false;
    }
  }

  TokenStorage? get _storage =>
      Get.isRegistered<TokenStorage>() ? Get.find<TokenStorage>() : null;

  Future<void> _saveProfileSnapshot(UserWithStats data) async {
    final store = offlineStore;
    if (store == null) return;
    try {
      await store.replaceResource(_profileResource, {
        _profileId: {'user': data.user.toJson(), 'stats': data.stats.toJson()},
      });
    } catch (_) {
      // Snapshot pelengkap; gagal menyimpan tidak menggagalkan tampilan.
    }
  }

  Future<void> _restoreOfflineProfile() async {
    UserWithStats? cached;
    final store = offlineStore;
    if (store != null) {
      try {
        final items = await store.readResource(_profileResource);
        if (items.isNotEmpty) {
          cached = UserWithStats.fromJson(items.first);
        }
      } catch (_) {
        // Snapshot rusak diabaikan; lanjut fallback user sesi.
      }
    }
    if (cached != null) {
      user.value = cached.user;
      stats.value = cached.stats;
    }
    if (user.value == null && Get.isRegistered<AuthController>()) {
      user.value = Get.find<AuthController>().user.value;
    }
    // Bila masih ada data profil (dari snapshot / sesi), jangan tampilkan
    // layar error penuh; cukup data terakhir.
    if (user.value != null) errorMessage.value = null;
  }

  Future<void> _syncPendingTheme() async {
    final storage = _storage;
    if (storage == null) return;
    final pending = await storage.readThemePending();
    themePending.value = pending;
    if (!pending) return;
    final local = await storage.readTheme() ?? theme.value;
    try {
      final updated = await _service.update(UpdateMeRequest(theme: local));
      user.value = updated;
      await _syncAuthUser(updated);
      await storage.saveThemePending(false);
      themePending.value = false;
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        // Tetap pending; coba lagi saat online berikutnya.
        return;
      }
      // Server menolak tema (mis. sesi tidak valid): buang pending.
      await storage.saveThemePending(false);
      themePending.value = false;
    } catch (_) {
      // Biarkan pending untuk dicoba lagi.
    }
  }

  Future<void> _syncAuthUser(User updated) async {
    if (Get.isRegistered<AuthController>()) {
      Get.find<AuthController>().user.value = updated;
    }
  }

  /// Tema local-first: langsung berlaku & disimpan di perangkat. Bila offline,
  /// tema TIDAK di-rollback; ditandai pending lalu disinkronkan saat online.
  Future<bool> setTheme(ThemePref pref) async {
    final previous = theme.value;
    theme.value = pref;
    Get.changeThemeMode(AppTheme.themeModeOf(pref));
    final storage = _storage;
    await storage?.saveTheme(pref);
    await storage?.saveThemePending(true);
    themePending.value = true;
    try {
      final updated = await _service.update(UpdateMeRequest(theme: pref));
      user.value = updated;
      await _syncAuthUser(updated);
      await storage?.saveThemePending(false);
      themePending.value = false;
      return true;
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        // Tersimpan lokal; snackbar/info pending ditangani tampilan.
        return true;
      }
      // Gagal non-jaringan: kembalikan pilihan lama.
      theme.value = previous;
      Get.changeThemeMode(AppTheme.themeModeOf(previous));
      await storage?.saveTheme(pref);
      await storage?.saveThemePending(false);
      themePending.value = false;
      errorMessage.value = e.message;
      return false;
    } catch (_) {
      theme.value = previous;
      Get.changeThemeMode(AppTheme.themeModeOf(previous));
      await storage?.saveTheme(pref);
      await storage?.saveThemePending(false);
      themePending.value = false;
      errorMessage.value = 'Terjadi kesalahan. Coba lagi.';
      return false;
    }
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
      errorMessage.value = error.isNetworkError
          ? offlineWriteMessage
          : error.message;
      return false;
    } catch (_) {
      onFail?.call();
      errorMessage.value = 'Terjadi kesalahan. Coba lagi.';
      return false;
    }
  }
}
