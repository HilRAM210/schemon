import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/entries_controller.dart';
import '../../models/api_error.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../models/history_item.dart';

import '../../utils/date_helper.dart';

import '../widgets/amount_text.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_toast.dart';
import '../widgets/state_view.dart';
import '../widgets/status_chip.dart';
import '../widgets/type_icon.dart';
import 'entry_form_sheet.dart';

class EntriesPage extends StatefulWidget {
  const EntriesPage({super.key});

  @override
  State<EntriesPage> createState() => _EntriesPageState();
}

class _EntriesPageState extends State<EntriesPage> {
  final EntriesController controller = Get.find<EntriesController>();
  late final TextEditingController _searchField = TextEditingController(
    text: controller.search.value,
  );

  @override
  void dispose() {
    _searchField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Jadwal',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Obx(() {
                  final active =
                      controller.status.value != 'all' ||
                      controller.direction.value != 'all' ||
                      controller.sort.value != 'due' ||
                      controller.selectedTypeIds.isNotEmpty;
                  return IconButton.filledTonal(
                    tooltip: 'Filter dan urutkan',
                    onPressed: () => _openFilters(context, controller),
                    icon: Badge(
                      isLabelVisible: active,
                      child: const Icon(Icons.tune),
                    ),
                  );
                }),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchField,
              maxLength: 60,
              onChanged: controller.setSearch,
              decoration: InputDecoration(
                hintText: 'Cari jadwal, tipe, atau catatan',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: Obx(
                  () => controller.search.value.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            _searchField.clear();
                            controller.setSearch('');
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.entries.isEmpty) {
                return StateView.loading();
              }
              if (controller.errorMessage.value != null &&
                  controller.entries.isEmpty) {
                return StateView.error(
                  controller.errorMessage.value!,
                  onRetry: controller.load,
                );
              }
              if (controller.entries.isEmpty) {
                final filtered =
                    controller.search.value.isNotEmpty ||
                    controller.status.value != 'all' ||
                    controller.direction.value != 'all' ||
                    controller.selectedTypeIds.isNotEmpty;
                return RefreshIndicator(
                  onRefresh: controller.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 90),
                      StateView.empty(
                        filtered
                            ? 'Tidak ada jadwal yang cocok. Coba ubah kata pencarian atau filter.'
                            : 'Belum ada jadwal. Mulai dari satu jadwal untuk mengatur tagihan, langganan, cicilan, atau pemasukan.',
                        icon: filtered
                            ? Icons.search_off_outlined
                            : Icons.event_note_outlined,
                      ),
                    ],
                  ),
                );
              }
              final groups = _groupEntries(controller.entries);
              return RefreshIndicator(
                onRefresh: controller.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    if (controller.errorMessage.value != null)
                      _InlineError(message: controller.errorMessage.value!),
                    for (final group in groups.entries) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 14, bottom: 8),
                        child: Text(
                          group.key,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      for (final entry in group.value)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _EntryCard(
                            entry: entry,
                            onTap: () =>
                                _showEntryDetail(context, controller, entry),
                          ),
                        ),
                    ],
                    if (controller.hasMore)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Center(
                          child: TextButton.icon(
                            onPressed: controller.isLoadingMore.value
                                ? null
                                : () => controller.load(reset: false),
                            icon: controller.isLoadingMore.value
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.expand_more),
                            label: Text(
                              controller.isLoadingMore.value
                                  ? 'Memuat...'
                                  : 'Muat lebih banyak',
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${controller.entries.length} dari ${controller.total} jadwal',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Map<String, List<Entry>> _groupEntries(List<Entry> entries) {
    final groups = <String, List<Entry>>{};
    for (final entry in entries) {
      final label = entry.status == EntryStatus.done
          ? (entry.stopped != null ? 'Dihentikan' : 'Selesai')
          : dueGroupLabel(entry.dueDate);
      groups.putIfAbsent(label, () => []).add(entry);
    }
    return groups;
  }

  Future<void> _openFilters(
    BuildContext context,
    EntriesController controller,
  ) async {
    final key = GlobalKey<_EntryFilterFormState>();
    final result = await showAppBottomSheet<_EntryFilterValue>(
      context: context,
      title: 'Filter dan urutkan',
      builder: (_) => _EntryFilterForm(key: key, controller: controller),
      footer: Builder(
        builder: (sheetContext) => Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Atur ulang',
                variant: AppButtonVariant.ghost,
                onPressed: () => Navigator.pop(
                  sheetContext,
                  const _EntryFilterValue(
                    status: 'all',
                    direction: 'all',
                    sort: 'due',
                    typeIds: [],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'Terapkan',
                onPressed: () =>
                    Navigator.pop(sheetContext, key.currentState?.value),
              ),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    controller.status.value = result.status;
    controller.direction.value = result.direction;
    controller.sort.value = result.sort;
    controller.selectedTypeIds.assignAll(result.typeIds);
    await controller.load();
  }

  Future<void> _showEntryDetail(
    BuildContext context,
    EntriesController controller,
    Entry entry,
  ) async {
    final action = await showAppBottomSheet<_EntryDetailAction>(
      context: context,
      title: entry.name,
      subtitle: entry.type.name,
      builder: (sheetContext) =>
          _EntryDetails(entry: entry, controller: controller),
      footer: Builder(
        builder: (sheetContext) => Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Hapus',
                icon: Icons.delete_outline,
                variant: AppButtonVariant.danger,
                onPressed: () =>
                    Navigator.pop(sheetContext, _EntryDetailAction.delete),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'Ubah jadwal',
                icon: Icons.edit_outlined,
                onPressed: () =>
                    Navigator.pop(sheetContext, _EntryDetailAction.edit),
              ),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    if (action == _EntryDetailAction.edit) {
      await showEntryFormSheet(context, controller: controller, entry: entry);
      return;
    }
    final confirmed = await showAppBottomSheet<bool>(
      context: context,
      title: 'Hapus jadwal?',
      subtitle: '“${entry.name}” akan dihapus dari akun.',
      builder: (_) => const Text('Tindakan ini tidak dapat diurungkan.'),
      footer: Builder(
        builder: (sheetContext) => Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Batal',
                variant: AppButtonVariant.ghost,
                onPressed: () => Navigator.pop(sheetContext, false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'Hapus',
                variant: AppButtonVariant.dangerSolid,
                onPressed: () => Navigator.pop(sheetContext, true),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await controller.deleteEntry(entry.id);
      if (context.mounted) showAppToast(context, 'Jadwal dihapus.');
    } on ApiException catch (error) {
      if (context.mounted) showAppToast(context, error.message, long: true);
    }
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry, required this.onTap});

  final Entry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOpen = entry.mode == EntryMode.open;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              TypeIcon.fromSummary(entry.type, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (entry.exec == Exec.auto)
                          const StatusChip(kind: StatusChipKind.auto),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${entry.type.name} / ${formatShortDate(entry.dueDate)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (entry.stopped != null)
                          const StatusChip(kind: StatusChipKind.stopped)
                        else
                          StatusChip.fromStatus(entry.status),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              isOpen
                  ? Text(
                      'Terbuka',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : AmountText(
                      amount: entry.amount,
                      currency: entry.currency,
                      direction: entry.direction,
                      signed: false,
                      style: theme.textTheme.bodySmall,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryDetails extends StatelessWidget {
  const _EntryDetails({required this.entry, required this.controller});

  final Entry entry;
  final EntriesController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cycle = entry.repeat
        ? 'Setiap ${entry.every} ${_unitLabel(entry.unit, entry.every)}'
        : 'Tidak berulang';
    return ListView(
      shrinkWrap: true,
      children: [
        Row(
          children: [
            TypeIcon.fromSummary(entry.type, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.type.name,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  entry.mode == EntryMode.open
                      ? const Text('Nominal terbuka')
                      : AmountText(
                          amount: entry.amount,
                          currency: entry.currency,
                          direction: entry.direction,
                          signed: false,
                        ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _DetailRow(label: 'Jatuh tempo', value: formatLongDate(entry.dueDate)),
        _DetailRow(label: 'Pengulangan', value: cycle),
        _DetailRow(
          label: 'Pencatatan',
          value: entry.exec == Exec.auto ? 'Otomatis' : 'Manual',
        ),
        if (entry.tenorTotal != null)
          _DetailRow(
            label: 'Progres tenor',
            value: '${entry.paidCount} dari ${entry.tenorTotal} periode',
          ),
        if (entry.rem.isNotEmpty)
          _DetailRow(
            label: 'Pengingat',
            value: entry.rem.map((day) => 'H-$day').join(', '),
          ),
        if (entry.notes?.isNotEmpty == true) ...[
          const SizedBox(height: 14),
          Text(
            'Catatan',
            style: textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(entry.notes!),
        ],
        const SizedBox(height: 18),
        _HistoryPreview(controller: controller, entryId: entry.id),
      ],
    );
  }
}

class _HistoryPreview extends StatelessWidget {
  const _HistoryPreview({required this.controller, required this.entryId});

  final EntriesController controller;
  final String entryId;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<HistoryItem>>(
    future: controller.fetchRecentHistory(entryId),
    builder: (context, snapshot) {
      final theme = Theme.of(context);
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: LinearProgressIndicator(),
        );
      }
      if (snapshot.hasError) {
        final error = snapshot.error;
        final message = error is ApiException
            ? error.message
            : 'Riwayat belum dapat dimuat.';
        return Text(
          message,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.error,
          ),
        );
      }
      final history = snapshot.data ?? const <HistoryItem>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Riwayat terbaru',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          if (history.isEmpty)
            Text(
              'Belum ada riwayat pembayaran.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            for (final item in history)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(formatShortDate(item.date)),
                subtitle: item.auto ? const Text('Tercatat otomatis') : null,
                trailing: AmountText(
                  amount: item.amount,
                  currency: item.currency,
                  direction: item.direction,
                  signed: false,
                  style: theme.textTheme.bodySmall,
                ),
              ),
        ],
      );
    },
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

String _unitLabel(ScheduleUnit unit, int every) {
  final label = switch (unit) {
    ScheduleUnit.day => 'hari',
    ScheduleUnit.week => 'minggu',
    ScheduleUnit.month => 'bulan',
    ScheduleUnit.year => 'tahun',
  };
  return every == 1 ? label : label;
}

enum _EntryDetailAction { edit, delete }

class _EntryFilterValue {
  const _EntryFilterValue({
    required this.status,
    required this.direction,
    required this.sort,
    required this.typeIds,
  });

  final String status;
  final String direction;
  final String sort;
  final List<String> typeIds;
}

class _EntryFilterForm extends StatefulWidget {
  const _EntryFilterForm({super.key, required this.controller});

  final EntriesController controller;

  @override
  State<_EntryFilterForm> createState() => _EntryFilterFormState();
}

class _EntryFilterFormState extends State<_EntryFilterForm> {
  late String _status = widget.controller.status.value;
  late String _direction = widget.controller.direction.value;
  late String _sort = widget.controller.sort.value;
  late final Set<String> _types = widget.controller.selectedTypeIds.toSet();

  _EntryFilterValue get value => _EntryFilterValue(
    status: _status,
    direction: _direction,
    sort: _sort,
    typeIds: _types.toList(),
  );

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      DropdownButtonFormField<String>(
        initialValue: _status,
        decoration: const InputDecoration(labelText: 'Status'),
        items: const [
          DropdownMenuItem(value: 'all', child: Text('Semua status aktif')),
          DropdownMenuItem(value: 'overdue', child: Text('Terlambat')),
          DropdownMenuItem(value: 'soon', child: Text('Segera')),
          DropdownMenuItem(value: 'done', child: Text('Selesai')),
          DropdownMenuItem(value: 'stopped', child: Text('Dihentikan')),
        ],
        onChanged: (value) => setState(() => _status = value ?? 'all'),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: _direction,
        decoration: const InputDecoration(labelText: 'Jenis dana'),
        items: const [
          DropdownMenuItem(
            value: 'all',
            child: Text('Pemasukan dan pengeluaran'),
          ),
          DropdownMenuItem(value: 'out', child: Text('Pengeluaran')),
          DropdownMenuItem(value: 'in', child: Text('Pemasukan')),
        ],
        onChanged: (value) => setState(() => _direction = value ?? 'all'),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: _sort,
        decoration: const InputDecoration(labelText: 'Urutkan'),
        items: const [
          DropdownMenuItem(value: 'due', child: Text('Jatuh tempo terdekat')),
          DropdownMenuItem(value: 'amount', child: Text('Nominal terbesar')),
          DropdownMenuItem(value: 'name', child: Text('Nama A-Z')),
        ],
        onChanged: (value) => setState(() => _sort = value ?? 'due'),
      ),
      const SizedBox(height: 16),
      Text(
        'Tipe',
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      for (final type in widget.controller.types)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _types.contains(type.id),
          title: Text(type.name),
          secondary: TypeIcon.fromType(type, size: 34),
          onChanged: (selected) => setState(() {
            selected == true ? _types.add(type.id) : _types.remove(type.id);
          }),
        ),
    ],
  );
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
