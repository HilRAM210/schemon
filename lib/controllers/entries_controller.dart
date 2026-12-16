import 'dart:async';

import 'package:get/get.dart';

import '../models/api_error.dart';
import '../models/entry.dart';
import '../models/history_item.dart';
import '../models/inputs.dart';
import '../models/query_filters.dart';
import '../models/schedule_type.dart';
import '../services/dashboard_service.dart';
import '../services/entries_service.dart';
import '../services/types_service.dart';

class EntriesController extends GetxController {
  EntriesController(
    this._entriesService,
    this._typesService,
    this._dashboardService,
  );

  static const pageSize = 20;

  final EntriesService _entriesService;
  final TypesService _typesService;
  final DashboardService _dashboardService;
  final entries = <Entry>[].obs;
  final types = <ScheduleType>[].obs;
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final errorMessage = RxnString();
  final status = 'all'.obs;
  final direction = 'all'.obs;
  final sort = 'due'.obs;
  final selectedTypeIds = <String>[].obs;
  final total = 0.obs;
  final hasMore = false.obs;

  /// Jumlah jadwal selesai yang cocok dengan pencarian aktif, dipakai untuk
  /// tombol "Lihat N jadwal selesai yang cocok".
  final doneMatchCount = 0.obs;

  /// Jumlah pengingat yang perlu perhatian (badge lonceng di header).
  final attentionCount = 0.obs;

  /// Id jadwal yang baru disimpan, memicu kilat hijau di kartunya.
  final flashEntryId = RxnString();
  Timer? _flashTimer;

  /// Ringkasan tanpa filter untuk tab Beranda, terpisah dari daftar yang
  /// sedang difilter/dicari.
  final dashboardItems = <Entry>[].obs;
  final dashboardTotal = 0.obs;
  final isDashboardLoading = false.obs;
  final hasQuery = false.obs;

  String _search = '';
  Timer? _searchTimer;
  int _generation = 0;
  bool _typesLoaded = false;

  String get search => _search;

  bool get isFiltered =>
      _search.isNotEmpty ||
      status.value != 'all' ||
      direction.value != 'all' ||
      selectedTypeIds.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    load();
    loadDashboard();
  }

  /// Teks pencarian disimpan tanpa Rx agar tiap ketikan tidak me-rebuild
  /// seluruh daftar; panggilan jaringan tetap di-debounce.
  void setSearch(String value) {
    _search = value;
    hasQuery.value = value.isNotEmpty;
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 300), () => load());
  }

  Future<void> load({bool reset = true}) async {
    if (reset) {
      _generation++;
      isLoadingMore.value = false;
      isLoading.value = true;
      errorMessage.value = null;
    } else {
      if (isLoading.value || isLoadingMore.value || !hasMore.value) return;
      isLoadingMore.value = true;
    }

    final generation = _generation;
    try {
      if (!_typesLoaded) {
        final loadedTypes = await _typesService.fetchAll();
        if (generation != _generation) return;
        types.assignAll(loadedTypes);
        _typesLoaded = true;
      }

      final result = await _entriesService.fetchAll(
        EntryFilter(
          q: _search.trim().isEmpty ? null : _search.trim(),
          status: status.value,
          direction: direction.value,
          typeIds: selectedTypeIds.isEmpty
              ? null
              : selectedTypeIds.toList(growable: false),
          sort: sort.value,
          limit: pageSize,
          offset: reset ? 0 : entries.length,
        ),
      );
      if (generation != _generation) return;
      if (reset) {
        entries.assignAll(result.items);
      } else {
        entries.addAll(result.items);
      }
      total.value = result.total;
      hasMore.value = result.hasMore;
      if (reset) unawaited(_loadDoneMatchCount(generation));
    } on ApiException catch (error) {
      if (generation == _generation) errorMessage.value = error.message;
    } catch (_) {
      if (generation == _generation) {
        errorMessage.value = 'Terjadi kesalahan. Coba lagi.';
      }
    } finally {
      if (generation == _generation) {
        isLoading.value = false;
        isLoadingMore.value = false;
      }
    }
  }

  /// Hitung jadwal selesai yang cocok pencarian aktif (hanya saat status
  /// "Aktif"); kegagalan diabaikan karena tombolnya hanya pelengkap.
  Future<void> _loadDoneMatchCount(int generation) async {
    if (!hasQuery.value || status.value != 'all') {
      doneMatchCount.value = 0;
      return;
    }
    final count = await countMatches(status: 'done');
    if (generation == _generation) doneMatchCount.value = count < 0 ? 0 : count;
  }

  /// Data tanpa filter untuk tab Beranda (total jadwal aktif + 5 terdekat),
  /// sekaligus jumlah pengingat untuk badge lonceng.
  Future<void> loadDashboard() async {
    isDashboardLoading.value = true;
    try {
      final result = await _entriesService.fetchAll(
        const EntryFilter(sort: 'due', limit: 5),
      );
      dashboardItems.assignAll(result.items);
      dashboardTotal.value = result.total;
    } catch (_) {
      // Ringkasan Beranda bersifat pelengkap, layar utama tetap dapat dipakai.
    } finally {
      isDashboardLoading.value = false;
    }
    try {
      attentionCount.value = (await _dashboardService.fetch()).attentionCount;
    } catch (_) {
      // Badge hanya pelengkap; biarkan nilai lama bila gagal.
    }
  }

  /// Hitung jumlah jadwal yang cocok dengan kombinasi filter tertentu,
  /// dipakai sebagai pratinjau di sheet filter (limit 1, hanya `total`).
  Future<int> countMatches({
    String? status,
    String? direction,
    List<String>? typeIds,
  }) async {
    try {
      final result = await _entriesService.fetchAll(
        EntryFilter(
          q: _search.trim().isEmpty ? null : _search.trim(),
          status: status,
          direction: direction,
          typeIds: typeIds,
          sort: sort.value,
          limit: 1,
        ),
      );
      return result.total;
    } catch (_) {
      return -1;
    }
  }

  Future<void> refreshTypes() async {
    final loadedTypes = await _typesService.fetchAll();
    types.assignAll(loadedTypes);
    _typesLoaded = true;
  }

  Future<void> createEntry(EntryInput input) async {
    final entry = await _entriesService.create(input);
    _flash(entry.id);
    await load();
    unawaited(loadDashboard());
  }

  Future<void> updateEntry(String id, EntryUpdate input) async {
    final entry = await _entriesService.update(id, input);
    _flash(entry.id);
    await load();
    unawaited(loadDashboard());
  }

  /// Nyalakan kilat hijau di kartu jadwal selama 1,5 detik.
  void _flash(String id) {
    flashEntryId.value = id;
    _flashTimer?.cancel();
    _flashTimer = Timer(
      const Duration(milliseconds: 1500),
      () => flashEntryId.value = null,
    );
  }

  Future<void> deleteEntry(String id) async {
    await _entriesService.remove(id);
    await load();
    unawaited(loadDashboard());
  }

  Future<List<HistoryItem>> fetchRecentHistory(String id) async {
    final result = await _entriesService.fetchHistory(id);
    return result.items.take(4).toList(growable: false);
  }

  /// Ganti jadwal di daftar utama dan ringkasan beranda secara lokal tanpa
  /// menunggu refresh jaringan, dipakai setelah aksi pada jadwal.
  void updateLocalEntry(Entry updated) {
    final index = entries.indexWhere((item) => item.id == updated.id);
    if (index >= 0) entries[index] = updated;
    final dashboardIndex = dashboardItems.indexWhere(
      (item) => item.id == updated.id,
    );
    if (dashboardIndex >= 0) dashboardItems[dashboardIndex] = updated;
  }

  @override
  void onClose() {
    _searchTimer?.cancel();
    _flashTimer?.cancel();
    super.onClose();
  }
}
