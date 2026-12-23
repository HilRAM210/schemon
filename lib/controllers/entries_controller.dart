import 'dart:async';

import 'package:get/get.dart';

import '../models/action_result.dart';
import '../models/api_error.dart';
import '../models/entry.dart';
import '../models/history_item.dart';
import '../models/inputs.dart';
import '../models/query_filters.dart';
import '../models/schedule_type.dart';
import '../repositories/entries_repository.dart';
import '../repositories/types_repository.dart';
import '../services/entries_service.dart';
import '../services/history_service.dart';
import '../services/types_service.dart';
import 'dashboard_controller.dart';
import 'notifications_controller.dart';
import 'types_controller.dart';

class EntriesController extends GetxController {
  EntriesController(
    this._entriesService,
    this._typesService,
    this._historyService, {
    this.repository,
    this.typesRepository,
  });

  static const pageSize = 20;

  final EntriesService _entriesService;
  final TypesService _typesService;
  final HistoryService _historyService;
  final EntriesRepository? repository;
  final TypesRepository? typesRepository;
  final entries = <Entry>[].obs;

  /// Data mode riwayat (filter "Selesai"): catatan pembayaran global dari
  /// `GET /v1/history`.
  final historyItems = <HistoryItem>[].obs;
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

  /// Id jadwal yang baru disimpan, memicu kilat hijau di kartunya.
  final flashEntryId = RxnString();
  Timer? _flashTimer;

  final hasQuery = false.obs;

  String _search = '';
  Timer? _searchTimer;
  int _generation = 0;
  bool _typesLoaded = false;

  String get search => _search;

  /// Mode riwayat aktif saat filter status "Selesai".
  bool get isHistory => status.value == 'done';

  /// Peta urutan lokal ke milik API riwayat (`new/old/amount/name`).
  String get _historySort => switch (sort.value) {
    'old' => 'old',
    'amount' => 'amount',
    'name' => 'name',
    _ => 'new',
  };

  bool get isFiltered =>
      hasQuery.value ||
      status.value != 'all' ||
      direction.value != 'all' ||
      selectedTypeIds.isNotEmpty;

  /// Indeks perubahan data akibat filter/pencarian; tampilan memakainya untuk
  /// animasi perpindahan dan mereset posisi gulir.
  final listEpoch = 0.obs;

  String _loadedSignature = '';

  /// Kombinasi filter yang cocok dengan data yang sedang tampil. Query
  /// pencarian sengaja dikecualikan agar hasil ketikan tidak berkedip.
  String get _signature =>
      '${status.value}|${direction.value}|${sort.value}|'
      '${selectedTypeIds.join(',')}';

  /// `true` bila data yang tampil belum sesuai dengan filter aktif, mis. baru
  /// pindah antar filter cepat dan hasil barunya belum datang.
  bool get dataStale => _loadedSignature != _signature;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  /// Teks pencarian disimpan tanpa Rx agar tiap ketikan tidak me-rebuild
  /// seluruh daftar; panggilan jaringan tetap di-debounce.
  void setSearch(String value) {
    _search = value;
    hasQuery.value = value.isNotEmpty;
    _cancelSearch();
    _searchTimer = Timer(const Duration(milliseconds: 300), () {
      _searchTimer = null;
      load(animate: true);
    });
  }

  /// Hapus pencarian dan muat ulang saat itu juga (tombol silang).
  void clearSearch() {
    _cancelSearch();
    _search = '';
    hasQuery.value = false;
    load(animate: true);
  }

  /// Filter cepat bar atas: terapkan status dan muat ulang saat itu juga
  /// (tanpa jeda pencarian).
  void applyQuickFilter(String value) {
    _cancelSearch();
    _search = '';
    hasQuery.value = false;
    status.value = value;
    direction.value = 'all';
    selectedTypeIds.clear();
    load(animate: true);
  }

  /// Preset dari pintasan statistik Beranda: terapkan status dan arah,
  /// reset sisanya (termasuk urutan), lalu muat ulang tanpa jeda.
  void applyFilterPreset({String status = 'all', String direction = 'all'}) {
    _cancelSearch();
    _search = '';
    hasQuery.value = false;
    this.status.value = status;
    this.direction.value = direction;
    sort.value = 'due';
    selectedTypeIds.clear();
    load(animate: true);
  }

  /// Hapus semua filter dan pencarian, lalu muat ulang tanpa jeda.
  void clearFilters() {
    _cancelSearch();
    _search = '';
    hasQuery.value = false;
    status.value = 'all';
    direction.value = 'all';
    sort.value = 'due';
    selectedTypeIds.clear();
    load(animate: true);
  }

  void _cancelSearch() {
    _searchTimer?.cancel();
    _searchTimer = null;
  }

  /// Muat daftar. [animate] menandai hasil gantian yang perlu dianimasikan
  /// tampilan (ganti filter/pencarian); tarik-refresh dan "Muat lebih banyak"
  /// tidak memakainya.
  Future<void> load({bool reset = true, bool animate = false}) async {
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
        final loadedTypes =
            await (typesRepository?.fetchAll() ?? _typesService.fetchAll());
        if (generation != _generation) return;
        types.assignAll(loadedTypes);
        _typesLoaded = true;
      }

      if (isHistory) {
        final filter = HistoryFilter(
          q: _search.trim().isEmpty ? null : _search.trim(),
          direction: direction.value,
          typeIds: selectedTypeIds.isEmpty
              ? null
              : selectedTypeIds.toList(growable: false),
          sort: _historySort,
          limit: pageSize,
          offset: reset ? 0 : historyItems.length,
        );
        final result =
            await (repository?.fetchHistory(filter) ??
                _historyService.fetchAll(filter));
        if (generation != _generation) return;
        if (reset) {
          historyItems.assignAll(result.items);
        } else {
          historyItems.addAll(result.items);
        }
        total.value = result.total;
        hasMore.value = result.hasMore;
      } else {
        final filter = EntryFilter(
          q: _search.trim().isEmpty ? null : _search.trim(),
          status: status.value,
          direction: direction.value,
          typeIds: selectedTypeIds.isEmpty
              ? null
              : selectedTypeIds.toList(growable: false),
          // "old" hanya berlaku di mode riwayat.
          sort: sort.value == 'old' ? 'due' : sort.value,
          limit: pageSize,
          offset: reset ? 0 : entries.length,
        );
        final result =
            await (repository?.fetchEntries(filter) ??
                _entriesService.fetchAll(filter));
        if (generation != _generation) return;
        if (reset) {
          entries.assignAll(result.items);
        } else {
          entries.addAll(result.items);
        }
        total.value = result.total;
        hasMore.value = result.hasMore;
      }
      if (reset) {
        _loadedSignature = _signature;
        if (animate) listEpoch.value++;
        unawaited(_loadDoneMatchCount(generation));
      }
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

  /// Ringkasan Beranda dan antrian pengingat ikut disegarkan setelah mutasi
  /// jadwal: server otomatis menambah pengingat pengingat langsung saat
  /// jadwal baru memenuhi hari pengingat, dan menghapus yang sudah selesai.
  void _refreshDashboardAfterMutation() {
    if (Get.isRegistered<DashboardController>()) {
      unawaited(Get.find<DashboardController>().load());
    }
    if (Get.isRegistered<NotificationsController>()) {
      unawaited(Get.find<NotificationsController>().load());
    }
  }

  /// Hitung jumlah jadwal yang cocok dengan kombinasi filter tertentu,
  /// dipakai sebagai pratinjau di sheet filter (limit 1, hanya `total`).
  /// Status "Selesai" dihitung dari data riwayat.
  Future<int> countMatches({
    String? status,
    String? direction,
    List<String>? typeIds,
  }) async {
    try {
      if (status == 'done') {
        final filter = HistoryFilter(
          q: _search.trim().isEmpty ? null : _search.trim(),
          direction: direction,
          typeIds: typeIds,
          sort: 'new',
          limit: 1,
        );
        final repo = repository;
        if (repo != null) {
          return await repo.countHistory(filter: filter);
        }
        final result = await _historyService.fetchAll(filter);
        return result.total;
      }
      final filter = EntryFilter(
        q: _search.trim().isEmpty ? null : _search.trim(),
        status: status,
        direction: direction,
        typeIds: typeIds,
        sort: sort.value == 'old' ? 'due' : sort.value,
        limit: 1,
      );
      final repo = repository;
      if (repo != null) {
        return await repo.countEntries(filter: filter);
      }
      final result = await _entriesService.fetchAll(filter);
      return result.total;
    } catch (_) {
      return -1;
    }
  }

  Future<void> refreshTypes() async {
    final loadedTypes =
        await (typesRepository?.fetchAll() ?? _typesService.fetchAll());
    types.assignAll(loadedTypes);
    _typesLoaded = true;
  }

  void _syncAfterMutation() {
    final repo = repository;
    if (repo != null) unawaited(repo.syncAfterMutation());
  }

  /// Setelah jadwal bertambah/berubah/terhapus, jumlah pemakaian tipe ikut
  /// berubah. Muat ulang kedua cache tipe tanpa memicu tampilan loading.
  Future<void> _refreshTypesAfterMutation() async {
    try {
      await refreshTypes();
    } catch (_) {
      // Cache tipe menyusul saat dimuat berikutnya.
    }
    if (Get.isRegistered<TypesController>()) {
      await Get.find<TypesController>().refreshQuiet();
    }
  }

  Future<void> createEntry(EntryInput input) async {
    final entry = await _entriesService.create(input);
    _flash(entry.id);
    await load();
    _refreshDashboardAfterMutation();
    unawaited(_refreshTypesAfterMutation());
    _syncAfterMutation();
  }

  Future<void> updateEntry(String id, EntryUpdate input) async {
    final entry = await _entriesService.update(id, input);
    _flash(entry.id);
    await load();
    _refreshDashboardAfterMutation();
    unawaited(_refreshTypesAfterMutation());
    _syncAfterMutation();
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

  /// Hapus jadwal (soft delete). Hasilnya berisi pesan + batas waktu restore
  /// untuk toast "Urungkan".
  Future<DeleteEntryResult> deleteEntry(String id) async {
    final result = await _entriesService.remove(id);
    await load();
    _refreshDashboardAfterMutation();
    unawaited(_refreshTypesAfterMutation());
    _syncAfterMutation();
    return result;
  }

  /// Kembalikan jadwal yang dihapus beserta seluruh riwayatnya.
  Future<RestoreResult> restoreEntry(String id) async {
    final result = await _entriesService.restore(id);
    _flash(result.entry.id);
    await load();
    _refreshDashboardAfterMutation();
    unawaited(_refreshTypesAfterMutation());
    _syncAfterMutation();
    return result;
  }

  /// Ambil satu jadwal lengkap (dipakai membuka detail dari daftar riwayat).
  Future<Entry> fetchEntry(String id) =>
      repository?.fetchEntry(id) ?? _entriesService.fetch(id);

  /// Riwayat lengkap satu jadwal (fallback snapshot saat offline).
  Future<EntryHistoryResult> fetchEntryHistory(String id) =>
      repository?.fetchEntryHistory(id) ?? _entriesService.fetchHistory(id);

  Future<List<HistoryItem>> fetchRecentHistory(String id) async {
    final result = await fetchEntryHistory(id);
    return result.items.take(4).toList(growable: false);
  }

  /// Ganti jadwal di daftar utama secara lokal tanpa menunggu refresh
  /// jaringan, dipakai setelah aksi pada jadwal.
  void updateLocalEntry(Entry updated) {
    final index = entries.indexWhere((item) => item.id == updated.id);
    if (index >= 0) entries[index] = updated;
  }

  @override
  void onClose() {
    _searchTimer?.cancel();
    _flashTimer?.cancel();
    super.onClose();
  }
}
