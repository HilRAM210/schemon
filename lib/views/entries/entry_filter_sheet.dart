/// Sheet "Filter & Urutkan" sesuai prototipe: chip pil untuk urutan, status,
/// jenis, dan tipe multi-select, dengan hitungan hasil live di sub-header.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/entries_controller.dart';
import '../../models/schedule_type.dart';
import '../../utils/app_icons.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_pill_chip.dart';

const List<({String id, String label})> statusFilterOptions = [
  (id: 'all', label: 'Aktif'),
  (id: 'overdue', label: 'Terlambat'),
  (id: 'done', label: 'Selesai'),
  (id: 'stopped', label: 'Dihentikan'),
];

const List<({String id, String label})> sortFilterOptions = [
  (id: 'due', label: 'Jatuh tempo'),
  (id: 'amount', label: 'Nominal'),
  (id: 'name', label: 'Nama'),
];

/// Opsi urutan mode riwayat (status "Selesai"), salinan `HIST_SORT` prototipe.
const List<({String id, String label})> historySortFilterOptions = [
  (id: 'due', label: 'Terbaru'),
  (id: 'old', label: 'Terlama'),
  (id: 'amount', label: 'Nominal'),
  (id: 'name', label: 'Nama'),
];

const List<({String id, String label})> directionFilterOptions = [
  (id: 'all', label: 'Semua'),
  (id: 'out', label: 'Pengeluaran'),
  (id: 'in', label: 'Pemasukan'),
];

class EntryFilterValue {
  const EntryFilterValue({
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

/// Buka sheet filter; hasil `null` bila dibatalkan.
Future<EntryFilterValue?> showEntryFilterSheet(
  BuildContext context, {
  required EntriesController controller,
}) {
  final key = GlobalKey<_EntryFilterFormState>();
  final matchCount = ValueNotifier<int?>(null);
  return showAppBottomSheet<EntryFilterValue>(
    context: context,
    title: 'Filter & Urutkan',
    subtitleWidget: ValueListenableBuilder<int?>(
      valueListenable: matchCount,
      builder: (context, count, _) {
        final theme = Theme.of(context);
        return Text.rich(
          TextSpan(
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12.5,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            children: [
              if (count == null)
                const TextSpan(text: 'Menghitung jadwal yang cocok…')
              else ...[
                TextSpan(
                  text: '$count',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const TextSpan(text: ' jadwal cocok'),
              ],
            ],
          ),
        );
      },
    ),
    builder: (_) => _EntryFilterForm(
      key: key,
      controller: controller,
      matchCount: matchCount,
    ),
    footer: Builder(
      builder: (sheetContext) => Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Atur ulang',
              icon: Icons.refresh,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.pop(
                sheetContext,
                const EntryFilterValue(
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
              icon: Icons.check,
              onPressed: () =>
                  Navigator.pop(sheetContext, key.currentState?.value),
            ),
          ),
        ],
      ),
    ),
  );
}

class _EntryFilterForm extends StatefulWidget {
  const _EntryFilterForm({
    super.key,
    required this.controller,
    required this.matchCount,
  });

  final EntriesController controller;
  final ValueNotifier<int?> matchCount;

  @override
  State<_EntryFilterForm> createState() => _EntryFilterFormState();
}

class _EntryFilterFormState extends State<_EntryFilterForm> {
  late String _status = widget.controller.status.value;
  late String _direction = widget.controller.direction.value;
  late String _sort = widget.controller.sort.value;
  late final Set<String> _types = widget.controller.selectedTypeIds.toSet();
  Timer? _countTimer;

  EntryFilterValue get value => EntryFilterValue(
    status: _status,
    direction: _direction,
    sort: _sort,
    typeIds: _types.toList(),
  );

  @override
  void initState() {
    super.initState();
    _refreshCount();
  }

  @override
  void dispose() {
    _countTimer?.cancel();
    super.dispose();
  }

  void _onChanged(VoidCallback apply) {
    setState(apply);
    _refreshCount();
  }

  /// Pratinjau jumlah hasil dihitung dari server (debounce agar ringan).
  Future<void> _refreshCount() async {
    _countTimer?.cancel();
    _countTimer = Timer(const Duration(milliseconds: 300), () async {
      final count = await widget.controller.countMatches(
        status: _status,
        direction: _direction,
        typeIds: _types.toList(growable: false),
      );
      if (mounted) widget.matchCount.value = count < 0 ? null : count;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sectionTitle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurfaceVariant,
    );

    return ListView(
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Text('Urutkan', style: sectionTitle),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option
                in (_status == 'done'
                    ? historySortFilterOptions
                    : sortFilterOptions))
              _FilterChip(
                label: option.label,
                selected: _sort == option.id,
                onTap: () => _onChanged(() => _sort = option.id),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Status', style: sectionTitle),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in statusFilterOptions)
              _FilterChip(
                label: option.label,
                selected: _status == option.id,
                onTap: () => _onChanged(() {
                  _status = option.id;
                  // "Terlama" hanya berlaku di mode riwayat (status Selesai).
                  if (_status != 'done' && _sort == 'old') _sort = 'due';
                }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Jenis', style: sectionTitle),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in directionFilterOptions)
              _FilterChip(
                label: option.label,
                selected: _direction == option.id,
                onTap: () => _onChanged(() => _direction = option.id),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text('Tipe', style: sectionTitle),
            const SizedBox(width: 6),
            Text(
              '(boleh pilih beberapa)',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.7,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _FilterChip(
              label: 'Semua tipe',
              selected: _types.isEmpty,
              onTap: () => _onChanged(_types.clear),
            ),
            for (final ScheduleType type in widget.controller.types)
              _FilterChip(
                label: type.name,
                selected: _types.contains(type.id),
                icon: iconFromWire(type.icon),
                iconColor: AppColors.typeColor(type.color),
                onTap: () => _onChanged(() {
                  _types.contains(type.id)
                      ? _types.remove(type.id)
                      : _types.add(type.id);
                }),
              ),
          ],
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.iconColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return AppPillChip(
      label: label,
      variant: selected ? PillChipVariant.primary : PillChipVariant.neutral,
      fontSize: 12.5,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      icon: icon,
      iconColor: iconColor,
      onTap: onTap,
    );
  }
}
