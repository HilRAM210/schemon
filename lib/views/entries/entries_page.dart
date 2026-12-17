/// Tab Jadwal sesuai prototipe: pencarian, filter cepat, daftar bergrup
/// tanggal, dan pagination "Muat lebih banyak".
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/entries_controller.dart';
import '../../controllers/entry_actions_controller.dart';
import '../../models/api_error.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../models/history_item.dart';
import '../../utils/date_helper.dart';
import '../widgets/app_button.dart';
import '../widgets/app_content_width.dart';
import '../widgets/app_segmented.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_toast.dart';
import '../widgets/empty_illustration.dart';
import '../widgets/entry_card.dart';
import '../widgets/history_card.dart';
import '../widgets/pressable.dart';
import '../widgets/skeleton.dart';
import '../widgets/state_view.dart';
import '../widgets/swap_fade.dart';
import 'entry_detail_sheet.dart';
import 'entry_filter_sheet.dart';
import 'entry_form_sheet.dart';
import 'entry_history_sheet.dart';

/// Filter cepat di atas daftar, salinan `QUICK_FILTERS` prototipe.
const List<({String id, String label, String status})> _quickFilters = [
  (id: 'all', label: 'Aktif', status: 'all'),
  (id: 'overdue', label: 'Terlambat', status: 'overdue'),
  (id: 'done', label: 'Selesai', status: 'done'),
  (id: 'stopped', label: 'Dihentikan', status: 'stopped'),
];

class EntriesPage extends StatefulWidget {
  const EntriesPage({super.key});

  @override
  State<EntriesPage> createState() => _EntriesPageState();
}

class _EntriesPageState extends State<EntriesPage> {
  final EntriesController controller = Get.find<EntriesController>();
  final ScrollController _scroll = ScrollController();
  late final TextEditingController _searchField = TextEditingController(
    text: controller.search,
  );
  bool _showTop = false;
  late final Worker _epochWorker;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateTopButton);
    // Hasil filter/pencarian yang baru tiba selalu dimulai dari atas daftar.
    _epochWorker = ever<int>(controller.listEpoch, (_) => _jumpTop());
  }

  void _updateTopButton() {
    final show = _scroll.hasClients && _scroll.offset > 240;
    if (show != _showTop) setState(() => _showTop = show);
  }

  @override
  void dispose() {
    _epochWorker.dispose();
    _scroll.removeListener(_updateTopButton);
    _scroll.dispose();
    _searchField.dispose();
    super.dispose();
  }

  void _jumpTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      // Stretch: blok judul yang mengecil mengikuti teks tidak boleh
      // terdorong ke tengah oleh crossAxisAlignment default.
      child: AppContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jadwal',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Text(
                    'Semua jadwalmu di satu tempat.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _searchField,
                      maxLength: 60,
                      hintText: 'Cari jadwal',
                      prefixIcon: const Icon(Icons.search, size: 17),
                      suffixIcon: Obx(
                        () => controller.hasQuery.value
                            ? SizedBox(
                                width: 28,
                                height: 28,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  iconSize: 16,
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () {
                                    _searchField.clear();
                                    controller.clearSearch();
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      onChanged: controller.setSearch,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Obx(() {
                    final filterCount =
                        (controller.selectedTypeIds.isNotEmpty ? 1 : 0) +
                        (controller.status.value != 'all' ? 1 : 0) +
                        (controller.direction.value != 'all' ? 1 : 0) +
                        (controller.sort.value != 'due' ? 1 : 0);
                    return _FilterButton(
                      active: filterCount > 0,
                      count: filterCount,
                      onTap: () => _openFilters(context, controller),
                    );
                  }),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Obx(
                () => AppSegmented<String>(
                  compact: true,
                  options: [
                    for (final option in _quickFilters)
                      AppSegmentedOption(value: option.id, label: option.label),
                  ],
                  selected: _activeQuickFilter(controller),
                  onChanged: (id) {
                    final option = _quickFilters.firstWhere((o) => o.id == id);
                    _searchField.clear();
                    controller.applyQuickFilter(option.status);
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 2),
              child: Obx(() {
                final isHistory = controller.isHistory;
                final options = isHistory
                    ? historySortFilterOptions
                    : sortFilterOptions;
                final sortLabel = options
                    .firstWhere((o) => o.id == controller.sort.value)
                    .label;
                return Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          children: [
                            TextSpan(
                              text:
                                  '${controller.total.value} '
                                  '${isHistory ? 'riwayat' : 'jadwal'}, urut ',
                            ),
                            TextSpan(
                              text: sortLabel,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (controller.isFiltered)
                      GestureDetector(
                        onTap: () {
                          _searchField.clear();
                          controller.clearFilters();
                        },
                        child: Text(
                          'Hapus filter',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                  ],
                );
              }),
            ),
            Expanded(
              child: Obx(() {
                final listEmpty = controller.isHistory
                    ? controller.historyItems.isEmpty
                    : controller.entries.isEmpty;
                final loading = controller.isLoading.value;
                final stale = controller.dataStale;
                final epoch = controller.listEpoch.value;
                if (controller.errorMessage.value != null && listEmpty) {
                  return SwapFade(
                    tag: 'error',
                    epoch: epoch,
                    child: StateView.error(
                      controller.errorMessage.value!,
                      onRetry: controller.load,
                    ),
                  );
                }
                if (listEmpty && (loading || stale)) {
                  // Data belum sesuai filter aktif: jangan tampilkan empty state
                  // yang menyesatkan.
                  return SwapFade(
                    tag: 'loading',
                    epoch: epoch,
                    child: ListView(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: [
                        for (var i = 0; i < 6; i++) const SkeletonEntryCard(),
                      ],
                    ),
                  );
                }
                if (listEmpty) {
                  return SwapFade(
                    tag: 'empty',
                    epoch: epoch,
                    child: RefreshIndicator(
                      onRefresh: controller.load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 40),
                          if (controller.isHistory)
                            _EmptyHistory(
                              filtered: controller.isFiltered,
                              onClear: () {
                                _searchField.clear();
                                controller.clearFilters();
                              },
                            )
                          else
                            _EmptySchedule(
                              filtered: controller.isFiltered,
                              onClear: () {
                                _searchField.clear();
                                controller.clearFilters();
                              },
                              onAdd: () => showEntryFormSheet(
                                context,
                                controller: controller,
                              ),
                            ),
                          if (_showDoneHint(controller))
                            _DoneHint(controller: controller),
                        ],
                      ),
                    ),
                  );
                }

                final rows = _buildRows();
                final hasError = controller.errorMessage.value != null;
                final flashId = controller.flashEntryId.value;
                return SwapFade(
                  tag: 'list',
                  epoch: epoch,
                  child: AnimatedOpacity(
                    // Konten lama diredupkan selama hasil filter baru dimuat.
                    opacity: stale && loading ? 0.55 : 1,
                    duration: const Duration(milliseconds: 140),
                    child: Stack(
                      children: [
                        RefreshIndicator(
                          onRefresh: controller.load,
                          child: ListView.builder(
                            controller: _scroll,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                            itemCount:
                                rows.length +
                                (hasError ? 1 : 0) +
                                2, // footer pagination + hint selesai
                            itemBuilder: (context, index) {
                              if (hasError && index == 0) {
                                return _InlineError(
                                  message: controller.errorMessage.value!,
                                );
                              }
                              final rowIndex = index - (hasError ? 1 : 0);
                              if (rowIndex == rows.length) {
                                return _Pager(controller: controller);
                              }
                              if (rowIndex == rows.length + 1) {
                                return _showDoneHint(controller)
                                    ? _DoneHint(controller: controller)
                                    : const SizedBox.shrink();
                              }
                              return _buildRow(
                                context,
                                rows[rowIndex],
                                rowIndex,
                                flashId,
                              );
                            },
                          ),
                        ),
                        Positioned(
                          right: 16,
                          bottom: 16,
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 200),
                            scale: _showTop ? 1 : 0.6,
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 200),
                              opacity: _showTop ? 1 : 0,
                              child: IgnorePointer(
                                ignoring: !_showTop,
                                child: Pressable(
                                  onTap: () => _scroll.animateTo(
                                    0,
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeOut,
                                  ),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surface,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: theme.colorScheme.outlineVariant,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x0A0F172A),
                                          blurRadius: 16,
                                          offset: Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      Icons.arrow_upward,
                                      size: 18,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  bool _showDoneHint(EntriesController controller) =>
      controller.hasQuery.value &&
      controller.status.value == 'all' &&
      controller.doneMatchCount.value > 0;

  /// Chip cepat aktif bila status, arah, dan pilihan tipe persis sama.
  String _activeQuickFilter(EntriesController controller) {
    if (controller.selectedTypeIds.isNotEmpty) return '';
    for (final option in _quickFilters) {
      if (controller.status.value == option.status &&
          controller.direction.value == 'all') {
        return option.id;
      }
    }
    return '';
  }

  List<_ListRow> _buildRows() {
    if (controller.isHistory) return _buildHistoryRows();
    final entries = controller.entries;
    final grouped = controller.sort.value == 'due';
    if (!grouped) {
      return [for (final entry in entries) _ListRow.entry(entry)];
    }
    final groups = <String, List<Entry>>{};
    for (final entry in entries) {
      final label = entry.status == EntryStatus.done
          ? (entry.stopped != null ? 'Dihentikan' : 'Selesai')
          : dueGroupLabel(entry.dueDate);
      groups.putIfAbsent(label, () => []).add(entry);
    }
    return [
      for (final group in groups.entries) ...[
        _ListRow.header(group.key, group.value.length),
        for (final entry in group.value)
          _ListRow.entry(entry, groupLabel: group.key),
      ],
    ];
  }

  /// Mode riwayat: grup per tanggal bayar untuk urut Terbaru/Terlama,
  /// daftar datar untuk urut Nominal/Nama.
  List<_ListRow> _buildHistoryRows() {
    final items = controller.historyItems;
    final grouped =
        controller.sort.value == 'due' || controller.sort.value == 'old';
    if (!grouped) {
      return [for (final item in items) _ListRow.history(item)];
    }
    final groups = <String, List<HistoryItem>>{};
    for (final item in items) {
      groups.putIfAbsent(historyGroupLabel(item.date), () => []).add(item);
    }
    return [
      for (final group in groups.entries) ...[
        _ListRow.header(group.key, group.value.length),
        for (final item in group.value)
          _ListRow.history(item, groupLabel: group.key),
      ],
    ];
  }

  Widget _buildRow(
    BuildContext context,
    _ListRow row,
    int index,
    String? flashId,
  ) {
    final theme = Theme.of(context);
    return row.map(
      header: (label, count, isOverdue) => Padding(
        key: ValueKey('group-$label'),
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Row(
          children: [
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: isOverdue
                    ? AppColors.light.danger
                    : theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$count',
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 1,
                color: theme.colorScheme.outlineVariant,
              ),
            ),
          ],
        ),
      ),
      entry: (entry, groupLabel) {
        final grouped = controller.sort.value == 'due';
        return Padding(
          key: ValueKey(entry.id),
          padding: const EdgeInsets.only(bottom: 10),
          child: EntryCard(
            entry: entry,
            index: index,
            hideChip: grouped,
            hideDate: grouped && groupLabel != 'Terlambat',
            flash: flashId == entry.id,
            onTap: () => _showEntryDetail(context, controller, entry),
          ),
        );
      },
      history: (item, groupLabel) {
        final grouped =
            controller.sort.value == 'due' || controller.sort.value == 'old';
        return Padding(
          key: ValueKey('h-${item.id ?? '${item.entryId}-${item.date}'}'),
          padding: const EdgeInsets.only(bottom: 10),
          child: HistoryCard(
            item: item,
            type: controller.types.firstWhereOrNull(
              (type) => type.id == item.typeId,
            ),
            index: index,
            showDate: !grouped,
            onTap: () => _openHistoryItem(context, item),
          ),
        );
      },
    );
  }

  /// Buka Detail Riwayat dari daftar riwayat (baris tanpa id membuka Detail
  /// Jadwal). Entri lengkap diambil dulu karena kartu hanya ringkasan.
  Future<void> _openHistoryItem(BuildContext context, HistoryItem item) async {
    Entry entry;
    try {
      entry = await controller.fetchEntry(item.entryId);
    } on ApiException catch (error) {
      if (context.mounted) showAppToast(context, error.message, long: true);
      return;
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'Terjadi kesalahan. Coba lagi.', long: true);
      }
      return;
    }
    if (!context.mounted) return;
    if (item.id == null) {
      await showEntryDetailSheet(context, controller: controller, entry: entry);
    } else {
      await showEntryHistorySheet(
        context,
        entry: entry,
        item: item,
        actions: Get.find<EntryActionsController>(),
      );
    }
  }

  Future<void> _openFilters(
    BuildContext context,
    EntriesController controller,
  ) async {
    final result = await showEntryFilterSheet(context, controller: controller);
    if (result == null) return;
    controller.status.value = result.status;
    controller.direction.value = result.direction;
    controller.sort.value = result.sort;
    controller.selectedTypeIds.assignAll(result.typeIds);
    await controller.load(animate: true);
  }

  Future<void> _showEntryDetail(
    BuildContext context,
    EntriesController controller,
    Entry entry,
  ) => showEntryDetailSheet(context, controller: controller, entry: entry);
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.active,
    required this.count,
    required this.onTap,
  });

  final bool active;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: active ? palette.primarySoft : palette.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active
                ? palette.primary.withValues(alpha: 0.5)
                : palette.line,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Center(
              child: Icon(
                Icons.tune,
                size: 19,
                color: active ? palette.primary : palette.sub,
              ),
            ),
            if (active)
              Positioned(
                top: -6,
                right: -6,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 17),
                  height: 17,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: palette.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: theme.brightness == Brightness.dark
                          ? palette.ink
                          : Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({required this.controller});

  final EntriesController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metaStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 11.5,
      color: theme.colorScheme.onSurfaceVariant,
    );
    if (controller.total.value <= EntriesController.pageSize) {
      return const SizedBox.shrink();
    }
    if (!controller.hasMore.value) {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Text.rich(
          TextSpan(
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            children: [
              const TextSpan(text: 'Semua '),
              TextSpan(
                text: '${controller.total.value}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              TextSpan(
                text: controller.isHistory
                    ? ' riwayat sudah tampil.'
                    : ' jadwal sudah tampil.',
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        children: [
          AppButton(
            label: controller.isLoadingMore.value
                ? 'Memuat…'
                : 'Muat lebih banyak',
            icon: controller.isLoadingMore.value
                ? Icons.refresh
                : Icons.keyboard_arrow_down,
            variant: AppButtonVariant.ghost,
            expanded: true,
            loading: controller.isLoadingMore.value,
            onPressed: () => controller.load(reset: false),
          ),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              style: metaStyle,
              children: [
                const TextSpan(text: 'Menampilkan '),
                TextSpan(
                  text: controller.isHistory
                      ? '${controller.historyItems.length}'
                      : '${controller.entries.length}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const TextSpan(text: ' dari '),
                TextSpan(
                  text: '${controller.total.value}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DoneHint extends StatelessWidget {
  const _DoneHint({required this.controller});

  final EntriesController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: () {
            controller.status.value = 'done';
            controller.load(animate: true);
          },
          child: Text(
            'Lihat ${controller.doneMatchCount.value} jadwal selesai yang cocok',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptySchedule extends StatelessWidget {
  const _EmptySchedule({
    required this.filtered,
    required this.onClear,
    required this.onAdd,
  });

  final bool filtered;
  final VoidCallback onClear;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const EmptyIllustration(),
              const SizedBox(height: 8),
              Text(
                'Tidak ada yang cocok',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 250),
                child: Text(
                  'Coba kata kunci atau filter lain, atau tambah jadwal baru.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (filtered) ...[
                    AppButton(
                      label: 'Hapus filter',
                      icon: Icons.refresh,
                      variant: AppButtonVariant.secondary,
                      onPressed: onClear,
                    ),
                    const SizedBox(width: 8),
                  ],
                  AppButton(label: 'Tambah', icon: Icons.add, onPressed: onAdd),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.filtered, required this.onClear});

  final bool filtered;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const EmptyIllustration(),
              const SizedBox(height: 8),
              Text(
                'Belum ada riwayat',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 250),
                child: Text(
                  'Yang sudah dibayar atau diterima akan tercatat di sini.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (filtered) ...[
                const SizedBox(height: 8),
                AppButton(
                  label: 'Hapus filter',
                  icon: Icons.refresh,
                  variant: AppButtonVariant.secondary,
                  onPressed: onClear,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris daftar: header grup, kartu jadwal, atau kartu riwayat.
class _ListRow {
  const _ListRow.header(this.label, this.count)
    : entry = null,
      historyItem = null,
      groupLabel = null;

  const _ListRow.entry(Entry this.entry, {this.groupLabel})
    : label = null,
      count = 0,
      historyItem = null;

  const _ListRow.history(HistoryItem this.historyItem, {this.groupLabel})
    : label = null,
      count = 0,
      entry = null;

  final String? label;
  final int count;
  final Entry? entry;
  final HistoryItem? historyItem;

  /// Grup tempat baris ini berada (untuk aturan tanggal/chip).
  final String? groupLabel;

  T map<T>({
    required T Function(String label, int count, bool isOverdue) header,
    required T Function(Entry entry, String? groupLabel) entry,
    required T Function(HistoryItem item, String? groupLabel) history,
  }) {
    final historyValue = historyItem;
    if (historyValue != null) return history(historyValue, groupLabel);
    final entryValue = this.entry;
    if (entryValue != null) return entry(entryValue, groupLabel);
    return header(label!, count, label == 'Terlambat');
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.light.danger.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
