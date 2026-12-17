import 'package:get/get.dart';

import '../models/api_error.dart';
import '../models/inputs.dart';
import '../models/schedule_type.dart';
import '../services/types_service.dart';

class TypesController extends GetxController {
  TypesController(this._service);

  final TypesService _service;
  final types = <ScheduleType>[].obs;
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
      types.assignAll(await _service.fetchAll());
    } on ApiException catch (error) {
      errorMessage.value = error.message;
    } catch (_) {
      errorMessage.value = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Muat ulang tanpa memicu tampilan loading; dipakai setelah jadwal berubah
  /// supaya jumlah pemakaian tipe tetap segar.
  Future<void> refreshQuiet() async {
    try {
      types.assignAll(await _service.fetchAll());
    } catch (_) {
      // Data lama tetap tampil; akan disegarkan saat dimuat berikutnya.
    }
  }

  Future<void> createType(TypeInput input) async {
    await _service.create(input);
    await load();
  }

  Future<void> updateType(String id, TypeUpdate input) async {
    await _service.update(id, input);
    await load();
  }

  Future<void> setActive(ScheduleType type, bool active) async {
    final updated = await _service.setActive(type.id, active);
    final index = types.indexWhere((item) => item.id == type.id);
    if (index >= 0) types[index] = updated;
  }

  Future<void> deleteType(String id) async {
    await _service.remove(id);
    types.removeWhere((item) => item.id == id);
  }
}
