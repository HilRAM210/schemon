/// Data tab Beranda (`GET /v1/dashboard`): kartu "Perlu disiapkan",
/// statistik bulan berjalan, dan daftar jadwal terdekat.
library;

import 'package:get/get.dart';

import '../models/api_error.dart';
import '../models/dashboard.dart';
import '../services/dashboard_service.dart';

class DashboardController extends GetxController {
  DashboardController(this._dashboardService);

  final DashboardService _dashboardService;

  /// Rentang hari kartu "Perlu disiapkan": 7, 14, atau 30.
  final window = 14.obs;
  final data = Rxn<DashboardData>();
  final isLoading = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      data.value = await _dashboardService.fetch(window: window.value);
    } on ApiException catch (error) {
      errorMessage.value = error.message;
    } catch (_) {
      errorMessage.value = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Ganti rentang hari kartu; angka besar dianimasikan dari nilai lama.
  void setWindow(int days) {
    if (window.value == days) return;
    window.value = days;
    load();
  }
}
