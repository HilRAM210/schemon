/// Kartu jadwal khusus tab Beranda ("Jadwal Terdekat"): tanggal jatuh tempo
/// dijamin tampil utuh (tidak pernah ter-ellipsis) dan nominal + chip status
/// tidak berebut ruang dengan baris meta.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../utils/date_helper.dart';
import 'amount_text.dart';
import 'fade_up.dart';
import 'pressable.dart';
import 'status_chip.dart';
import 'tenor_bar.dart';
import 'type_icon.dart';

class DashboardEntryCard extends StatelessWidget {
  const DashboardEntryCard({
    super.key,
    required this.entry,
    this.onTap,
    this.index = 0,
  });

  final Entry entry;
  final VoidCallback? onTap;

  /// Urutan kartu untuk animasi masuk berjenjang.
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final isOpen = entry.mode == EntryMode.open && entry.amount == 0;
    final overdue =
        entry.status == EntryStatus.overdue && entry.stopped == null;
    final done = entry.status == EntryStatus.done;
    final chipHidden =
        entry.status == EntryStatus.soon ||
        entry.status == EntryStatus.upcoming;
    // Jadwal tercatat otomatis: Tetap, pencatatan otomatis, ada nominal.
    final canAuto =
        entry.exec == Exec.auto &&
        entry.mode == EntryMode.fixed &&
        entry.amount > 0 &&
        entry.stopped == null;
    final metaStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12.5,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final dateColor = overdue
        ? palette.danger
        : theme.colorScheme.onSurfaceVariant;

    return FadeUp(
      index: index,
      child: Pressable(
        onTap: onTap,
        child: Card(
          child: Opacity(
            opacity: done ? 0.7 : 1,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  TypeIcon.fromSummary(entry.type, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: done
                                ? theme.colorScheme.onSurfaceVariant
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 12,
                              color: dateColor,
                            ),
                            const SizedBox(width: 4),
                            // Satu kesatuan teks: ellipsis memakan ujung yang
                            // kurang penting (tipe, label otomatis) sehingga
                            // tanggal di depan tetap utuh selama masih muat.
                            Flexible(
                              child: Text.rich(
                                TextSpan(
                                  style: metaStyle,
                                  children: [
                                    TextSpan(
                                      text: formatDayDate(entry.dueDate),
                                      style: TextStyle(
                                        color: dateColor,
                                        fontWeight: overdue
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                      ),
                                    ),
                                    if (entry.type.name.isNotEmpty) ...[
                                      const TextSpan(text: ' · '),
                                      TextSpan(text: entry.type.name),
                                    ],
                                    if (canAuto && !chipHidden)
                                      TextSpan(
                                        text: ' · Otomatis',
                                        style: TextStyle(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                softWrap: false,
                              ),
                            ),
                          ],
                        ),
                        if (entry.tenorTotal != null) ...[
                          const SizedBox(height: 6),
                          TenorBar(
                            progress: entry.paidCount / entry.tenorTotal!,
                            label: '${entry.paidCount}/${entry.tenorTotal}',
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Kolom kanan intrinsik: tidak berbagi ruang dengan meta.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      isOpen
                          ? Text(
                              'Terbuka',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                fontStyle: FontStyle.italic,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            )
                          : AmountText(
                              amount: entry.amount,
                              currency: entry.currency,
                              direction: entry.direction,
                              signed: false,
                              prefix: entry.mode == EntryMode.estimate
                                  ? '±'
                                  : null,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                      const SizedBox(height: 6),
                      if (chipHidden)
                        canAuto
                            ? const StatusChip(kind: StatusChipKind.auto)
                            : const SizedBox.shrink()
                      else
                        entry.stopped != null
                            ? const StatusChip(kind: StatusChipKind.stopped)
                            : StatusChip.fromStatus(
                                entry.status,
                                tenor: entry.tenorTotal != null,
                              ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
