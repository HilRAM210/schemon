import 'dart:async';

import 'package:get/get.dart';

import '../models/api_error.dart';
import '../models/entry.dart';
import '../models/history_item.dart';
import '../models/inputs.dart';
import '../models/query_filters.dart';
import '../models/schedule_type.dart';
import '../services/entries_service.dart';
import '../services/types_service.dart';

class EntriesController extends GetxController {
  EntriesController(this._entriesService, this._typesService);

  static const pageSize = 20;

  final EntriesService _entriesService;
  final TypesService _typesService;
  final entries = <Entry>[].obs;
  final types = <ScheduleType>[].obs;
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final errorMessage = RxnString();
  final search = ''.obs;
  final status = 'all'.obs;
  final direction = 'all'.obs;
  final sort = 'due'.obs;
  final selectedTypeIds = <String>[].obs;

  Timer? _searchTimer;
  int _generation = 0;
  int total = 0;
  bool hasMore = false;
  bool _typesLoaded = false;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  void setSearch(String value) {
    search.value = value;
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
      if (isLoading.value || isLoadingMore.value || !hasMore) return;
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
          q: search.value.trim().isEmpty ? null : search.value.trim(),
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
      total = result.total;
      hasMore = result.hasMore;
    } on ApiException catch (error) {
      if (generation == _generation) errorMessage.value = error.message;
    } finally {
      if (generation == _generation) {
        isLoading.value = false;
        isLoadingMore.value = false;
      }
    }
  }

  Future<void> refreshTypes() async {
    final loadedTypes = await _typesService.fetchAll();
    types.assignAll(loadedTypes);
    _typesLoaded = true;
  }

  Future<void> createEntry(EntryInput input) async {
    await _entriesService.create(input);
    await load();
  }

  Future<void> updateEntry(String id, EntryUpdate input) async {
    await _entriesService.update(id, input);
    await load();
  }

  Future<void> deleteEntry(String id) async {
    await _entriesService.remove(id);
    await load();
  }

  Future<List<HistoryItem>> fetchRecentHistory(String id) async {
    final result = await _entriesService.fetchHistory(id);
    return result.items.take(4).toList(growable: false);
  }

  @override
  void onClose() {
    _searchTimer?.cancel();
    super.onClose();
  }
}
