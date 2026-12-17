/// Kartu kalender mini Beranda: baris minggu yang bisa dibuka jadi grid
/// sebulan, titik kejadian per hari, dan agenda hari terpilih.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/calendar_controller.dart';
import '../../controllers/entries_controller.dart';
import '../../models/api_error.dart';
import '../../models/enums.dart';
import '../../models/occurrence.dart';
import '../../models/schedule_type.dart';
import '../../utils/date_helper.dart';
import '../../utils/formatters.dart';
import '../entries/entry_detail_sheet.dart';
import '../widgets/app_pill_chip.dart';
import '../widgets/app_toast.dart';
import '../widgets/pressable.dart';
import '../widgets/skeleton.dart';
import '../widgets/status_chip.dart';
import '../widgets/type_icon.dart';

const _weekdayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

class CalendarCard extends StatelessWidget {
  const CalendarCard({super.key});

  @override
  Widget build(BuildContext context) {
    final calendar = Get.find<CalendarController>();
    final entries = Get.find<EntriesController>();
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Obx(() {
          final selected = calendar.selected.value;
          final expanded = calendar.expanded.value;
          // Semua state Rx dibaca di dalam closure Obx agar perubahan hasil
          // muat memicu rebuild; widget anak menerima data lewat parameter.
          final loading = calendar.isLoading.value;
          final error = calendar.errorMessage.value;
          // Membaca isNotEmpty di dalam closure Obx agar perubahan isi peta
          // kejadian memicu rebuild; widget anak menerimanya lewat parameter.
          final occurrences = calendar.occurrences;
          final hasOccurrences = occurrences.isNotEmpty;
          final types = entries.types.toList();
          final today = dateOnly(DateTime.now());
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(
                calendar: calendar,
                theme: theme,
                palette: palette,
                selected: selected,
                today: today,
                expanded: expanded,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final label in _weekdayLabels)
                    Expanded(
                      child: Center(
                        child: Text(
                          label,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _Grid(
                  calendar: calendar,
                  occurrences: occurrences,
                  theme: theme,
                  palette: palette,
                  selected: selected,
                  today: today,
                  expanded: expanded,
                ),
              ),
              _Toggle(calendar: calendar, expanded: expanded),
              Container(
                height: 1,
                margin: const EdgeInsets.only(top: 8),
                color: theme.colorScheme.outlineVariant,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                child: _Agenda(
                  context: context,
                  entries: entries,
                  loading: loading,
                  hasData: hasOccurrences,
                  errorMessage: error,
                  items: occurrences[toYmd(selected)] ?? const [],
                  types: types,
                  onRetry: () => calendar.load(force: true),
                  theme: theme,
                  palette: palette,
                  selected: selected,
                  today: today,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.calendar,
    required this.theme,
    required this.palette,
    required this.selected,
    required this.today,
    required this.expanded,
  });

  final CalendarController calendar;
  final ThemeData theme;
  final Palette palette;
  final DateTime selected;
  final DateTime today;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            formatMonthYear(selected),
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (!isSameDay(selected, today)) ...[
          Pressable(
            onTap: calendar.goToday,
            child: const AppPillChip(
              label: 'Hari ini',
              variant: PillChipVariant.primary,
            ),
          ),
          const SizedBox(width: 4),
        ],
        _NavButton(
          icon: Icons.chevron_left,
          tooltip: expanded ? 'Bulan sebelumnya' : 'Minggu sebelumnya',
          onTap: () => calendar.nav(-1),
          theme: theme,
        ),
        _NavButton(
          icon: Icons.chevron_right,
          tooltip: expanded ? 'Bulan berikutnya' : 'Minggu berikutnya',
          onTap: () => calendar.nav(1),
          theme: theme,
        ),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.theme,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      iconSize: 20,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, color: theme.colorScheme.onSurfaceVariant),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.calendar,
    required this.occurrences,
    required this.theme,
    required this.palette,
    required this.selected,
    required this.today,
    required this.expanded,
  });

  final CalendarController calendar;
  final Map<String, List<OccurrenceItem>> occurrences;
  final ThemeData theme;
  final Palette palette;
  final DateTime selected;
  final DateTime today;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final start = expanded
        ? mondayOf(DateTime(selected.year, selected.month, 1))
        : mondayOf(selected);
    final weeks = expanded
        ? (diffDays(DateTime(selected.year, selected.month + 1, 0), start) +
                  1 +
                  6) ~/
              7
        : 1;
    final days = [
      for (var i = 0; i < weeks * 7; i++) start.add(Duration(days: i)),
    ];
    return Column(
      children: [
        for (var week = 0; week < weeks; week++)
          Row(
            children: [
              for (var index = 0; index < 7; index++)
                Builder(
                  builder: (_) {
                    final day = days[week * 7 + index];
                    return Expanded(
                      child: _DayCell(
                        items: occurrences[toYmd(day)] ?? const [],
                        onTap: () => calendar.select(day),
                        theme: theme,
                        palette: palette,
                        day: day,
                        selected: selected,
                        today: today,
                        out: expanded && day.month != selected.month,
                      ),
                    );
                  },
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.items,
    required this.onTap,
    required this.theme,
    required this.palette,
    required this.day,
    required this.selected,
    required this.today,
    required this.out,
  });

  final List<OccurrenceItem> items;
  final VoidCallback onTap;
  final ThemeData theme;
  final Palette palette;
  final DateTime day;
  final DateTime selected;
  final DateTime today;
  final bool out;

  Color _dotColor(OccurrenceItem item) => switch (item.kind) {
    OccurrenceKind.overdue => palette.danger,
    OccurrenceKind.paid => theme.colorScheme.onSurfaceVariant.withValues(
      alpha: 0.4,
    ),
    _ =>
      item.direction == Direction.income
          ? palette.success
          : theme.colorScheme.primary,
  };

  @override
  Widget build(BuildContext context) {
    final isSelected = isSameDay(day, selected);
    final isToday = isSameDay(day, today);
    final color = isSelected
        ? theme.colorScheme.onPrimary
        : isToday
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface;

    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? theme.colorScheme.primary : null,
                border: isToday && !isSelected
                    ? Border.all(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.55,
                        ),
                        width: 1.5,
                      )
                    : null,
              ),
              child: Opacity(
                opacity: out ? 0.35 : 1,
                child: Text(
                  '${day.day}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                    color: color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 5,
              child: Opacity(
                opacity: out ? 0.35 : 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (index, item) in items.take(3).indexed) ...[
                      if (index > 0) const SizedBox(width: 3),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: _dotColor(item),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.calendar, required this.expanded});

  final CalendarController calendar;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Center(
      child: TextButton(
        onPressed: calendar.toggleExpanded,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              expanded ? 'Ringkas' : 'Lihat sebulan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              size: 16,
              color: color,
            ),
          ],
        ),
      ),
    );
  }
}

class _Agenda extends StatelessWidget {
  const _Agenda({
    required this.context,
    required this.entries,
    required this.loading,
    required this.hasData,
    required this.errorMessage,
    required this.items,
    required this.types,
    required this.onRetry,
    required this.theme,
    required this.palette,
    required this.selected,
    required this.today,
  });

  final BuildContext context;
  final EntriesController entries;
  final bool loading;
  final bool hasData;
  final String? errorMessage;
  final List<OccurrenceItem> items;
  final List<ScheduleType> types;
  final VoidCallback onRetry;
  final ThemeData theme;
  final Palette palette;
  final DateTime selected;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final diff = diffDays(selected, today);
    final prefix = diff == 0
        ? 'Hari ini, '
        : diff == 1
        ? 'Besok, '
        : '';
    final error = errorMessage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 4),
          child: Text(
            '$prefix${formatWeekdayDate(selected)}',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        if (error != null && !hasData)
          Row(
            children: [
              Expanded(
                child: Text(
                  error,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: const Text(
                  'Coba lagi',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          )
        else if (loading && !hasData)
          const _AgendaSkeleton()
        else if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              'Tidak ada jadwal.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12.5,
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.8,
                ),
              ),
            ),
          )
        else
          for (final item in items)
            _AgendaRow(
              onTap: () => _openEntry(this.context, item),
              theme: theme,
              palette: palette,
              types: types,
              item: item,
            ),
      ],
    );
  }

  Future<void> _openEntry(BuildContext context, OccurrenceItem item) async {
    try {
      final entry = await entries.fetchEntry(item.entryId);
      if (!context.mounted) return;
      await showEntryDetailSheet(context, controller: entries, entry: entry);
    } on ApiException catch (error) {
      if (context.mounted) {
        showAppToast(context, error.message, long: true);
      }
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'Terjadi kesalahan. Coba lagi.', long: true);
      }
    }
  }
}

class _AgendaRow extends StatelessWidget {
  const _AgendaRow({
    required this.onTap,
    required this.theme,
    required this.palette,
    required this.types,
    required this.item,
  });

  final VoidCallback onTap;
  final ThemeData theme;
  final Palette palette;
  final List<ScheduleType> types;
  final OccurrenceItem item;

  @override
  Widget build(BuildContext context) {
    final type = types.firstWhereOrNull((t) => t.id == item.typeId);
    final income = item.direction == Direction.income;
    final badge = switch (item.kind) {
      OccurrenceKind.paid => AppPillChip(
        label: income ? 'Diterima' : 'Dibayar',
        variant: PillChipVariant.success,
        icon: Icons.check,
      ),
      OccurrenceKind.overdue => const StatusChip(kind: StatusChipKind.overdue),
      _ => null,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            if (type != null)
              TypeIcon.fromType(type, size: 32)
            else
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.12,
                  ),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.event_note_outlined,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.entryName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    item.typeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatAmount(item.amount, item.currency.wire),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: income
                        ? palette.success
                        : theme.colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (badge != null) ...[const SizedBox(height: 3), badge],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AgendaSkeleton extends StatelessWidget {
  const _AgendaSkeleton();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Column(
        children: [
          for (var i = 0; i < 2; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  const SkeletonBox(width: 32, height: 32, radius: 9),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SkeletonLine(widthFactor: 0.5, height: 12),
                        SizedBox(height: 6),
                        SkeletonLine(widthFactor: 0.3, height: 9),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
