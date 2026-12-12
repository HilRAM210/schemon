/// Data profil + statistik untuk layar beranda sementara.
library;

import 'package:get/get.dart';

import '../models/api_error.dart';
import '../models/enums.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import '../app/theme/app_theme.dart';

class HomeController extends GetxController {
  HomeController(this._api);

  final ApiClient _api;

  final isLoading = true.obs;
  final errorMessage = RxnString();
  final theme = ThemePref.system.obs;

  User? user;
  UserStats? stats;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final data = await _api.get('/v1/me');
      final map = data as Map<String, dynamic>;
      user = User.fromJson(map['user'] as Map<String, dynamic>);
      stats = UserStats.fromJson(map['stats'] as Map<String, dynamic>);
      theme.value = user!.theme;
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
    try {
      await _api.patch('/v1/me', body: {'theme': pref.wire});
      return true;
    } on ApiException {
      theme.value = previous;
      Get.changeThemeMode(AppTheme.themeModeOf(previous));
      return false;
    }
  }
}
