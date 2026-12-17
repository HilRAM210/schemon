/// Kartu catatan riwayat pembayaran (mode "Selesai") sesuai prototipe:
/// nama jadwal, periode, nominal, dan badge Lunas/Diterima/Dibayar.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../models/enums.dart';
import '../../models/history_item.dart';
import '../../models/schedule_type.dart';
import '../../utils/date_helper.dart';
import '../../utils/formatters.dart';
import '../widgets/app_pill_chip.dart';
import '../widgets/fade_up.dart';
import '../widgets/pressable.dart';
import '../widgets/type_icon.dart';

class HistoryCard extends StatelessWidget {
  const HistoryCard({
    super.key,
    required this.item,
    required this.type,
    required this.onTap,
    this.index = 0,

    /// Tampilkan tanggal di sub-baris (dipakai saat daftar tidak digrup).
    this.showDate = false,
  });

  final HistoryItem item;
  final ScheduleType? type;
  final VoidCallback? onTap;
  final int index;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final income = item.direction == Direction.income;

    return FadeUp(
      index: index,
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.line),
            boxShadow: theme.brightness == Brightness.dark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x0A0F172A),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                    BoxShadow(
                      color: Color(0x0A0F172A),
                      blurRadius: 16,
                      offset: Offset(0, 5),
                    ),
                  ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (type != null)
                TypeIcon.fromType(type!, size: 40)
              else
                TypeIcon(icon: 'wallet', color: TypeColor.slate, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.entryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (showDate) ...[
                          Text(
                            formatShortDate(item.date),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 1,
                            height: 12,
                            color: theme.colorScheme.outlineVariant,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            item.typeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (item.auto) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.bolt,
                            size: 12,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 1),
                          Text(
                            'Otomatis',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatAmount(item.amount, item.currency.wire),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: income
                              ? palette.success
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    AppPillChip(
                      label: income ? 'Diterima' : 'Dibayar',
                      variant: PillChipVariant.success,
                      icon: Icons.check,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
