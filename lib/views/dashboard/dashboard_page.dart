/// Tab Beranda sesuai prototipe: sapaan, kartu "Perlu disiapkan" dengan
/// statistik periode terpilih, dan daftar "Jadwal Terdekat".
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/entries_controller.dart';
import '../../models/dashboard.dart';
import '../../utils/date_helper.dart';
import '../../utils/formatters.dart';
import '../entries/entry_detail_sheet.dart';
import '../entries/entry_form_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_content_width.dart';
import '../widgets/app_segmented.dart';
import '../widgets/entry_card.dart';
import '../widgets/pressable.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.onOpenSchedules});

  /// Pindah ke tab Jadwal dengan filter preset [status] dan [direction].
  final void Function(String status, String direction) onOpenSchedules;

  @override
  Widget build(BuildContext context) {
    final dashboard = Get.find<DashboardController>();
    final entries = Get.find<EntriesController>();
    final auth = Get.find<AuthController>();
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: dashboard.load,
        child: AppContentWidth(
          child: Obx(() {
            final data = dashboard.data.value;
            final user = auth.user.value;
            final name = (user?.nickname?.isNotEmpty ?? false)
                ? user!.nickname!
                : (user?.name ?? 'di Schemon');
            final attention = data?.attentionCount ?? 0;
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Text(
                  '${greeting()}, $name',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatLongDate(DateTime.now()),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text.rich(
                  TextSpan(
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    children: [
                      if (attention > 0)
                        TextSpan(
                          text: '$attention jadwal',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      TextSpan(
                        text: attention > 0
                            ? ' perlu perhatianmu.'
                            : 'Semua aman, tidak ada yang mendesak.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _PreparedCard(
                  dashboard: dashboard,
                  data: data,
                  usdRate: user?.usdRate ?? 0,
                  onStatNav: onOpenSchedules,
                ),
                const SizedBox(height: 16),
                SectionHeader(
                  title: 'Jadwal Terdekat',
                  actionLabel: 'Lihat semua',
                  onAction: () => onOpenSchedules('all', 'all'),
                ),
                if (dashboard.isLoading.value &&
                    (data == null || data.upcoming.isEmpty))
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SkeletonEntryCard(),
                      SkeletonEntryCard(),
                      SkeletonEntryCard(),
                    ],
                  )
                else if (data == null || data.upcoming.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          Icon(
                            Icons.event_note_outlined,
                            size: 38,
                            color: theme.colorScheme.outline,
                          ),
                          const SizedBox(height: 8),
                          const Text('Mulai dari satu jadwal'),
                          const SizedBox(height: 4),
                          Text(
                            'Catat tagihan, cicilan, atau gajimu. Schemon '
                            'yang akan mengingatkan.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            label: 'Tambah jadwal',
                            onPressed: () => showEntryFormSheet(
                              context,
                              controller: entries,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final (index, entry) in data.upcoming.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: EntryCard(
                        entry: entry,
                        index: index,
                        flash: entries.flashEntryId.value == entry.id,
                        onTap: () => showEntryDetailSheet(
                          context,
                          controller: entries,
                          entry: entry,
                        ),
                      ),
                    ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// Kartu "Perlu disiapkan": rentang hari, angka besar teranimasi, ringkasan
/// pengeluaran/pemasukan, dan pintasan statistik ke tab Jadwal.
class _PreparedCard extends StatelessWidget {
  const _PreparedCard({
    required this.dashboard,
    required this.data,
    required this.usdRate,
    required this.onStatNav,
  });

  final DashboardController dashboard;
  final DashboardData? data;
  final double usdRate;
  final void Function(String status, String direction) onStatNav;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final totals = data?.totals;
    final month = data?.month;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wrap: di layar sempit segmen turun ke baris berikutnya, tidak
            // pernah memaksa judul atau segmen terpotong.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 6,
              children: [
                Text(
                  'Perlu disiapkan',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(
                  // Lapang agar tiga label tidak menempel; di layar sempit
                  // turun baris sendiri lewat Wrap.
                  width:
                      216 *
                      MediaQuery.textScalerOf(context)
                          .scale(1)
                          .clamp(1.0, 1.4)
                          .toDouble(),
                  child: AppSegmented<int>(
                    compact: true,
                    options: const [
                      AppSegmentedOption(value: 7, label: '7 hari'),
                      AppSegmentedOption(value: 14, label: '14 hari'),
                      AppSegmentedOption(value: 30, label: '30 hari'),
                    ],
                    selected: dashboard.window.value,
                    onChanged: (days) => dashboard.setWindow(days),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _CountUpAmount(
              value: totals?.out ?? 0,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _SummaryChip(
                  icon: Icons.north_east,
                  color: palette.accent,
                  text:
                      '${totals?.nOut ?? 0} '
                      'pengeluaran',
                ),
                _SummaryChip(
                  icon: Icons.south_west,
                  color: palette.success,
                  text: 'Masuk ${formatAmount(totals?.inn ?? 0, 'IDR')}',
                  boldValue: true,
                ),
                if ((totals?.od ?? 0) > 0)
                  Pressable(
                    onTap: () => onStatNav('overdue', 'all'),
                    child: _SummaryChip(
                      icon: Icons.alarm,
                      color: palette.danger,
                      text: 'Termasuk ${totals!.od} terlambat',
                    ),
                  ),
              ],
            ),
            if (totals?.usd ?? false) ...[
              const SizedBox(height: 6),
              Text(
                'Termasuk USD dengan kurs ${formatAmount(usdRate, 'IDR')} '
                'per \$1.',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(height: 1, color: theme.colorScheme.outlineVariant),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MonthTile(
                    label: 'Dibayar bulan ini',
                    value: formatAmount(month?.out ?? 0, 'IDR'),
                    color: theme.colorScheme.onSurface,
                    onTap: () => onStatNav('done', 'out'),
                  ),
                ),
                const SizedBox(width: 12),
                Container(width: 1, height: 34, color: palette.line),
                const SizedBox(width: 12),
                Expanded(
                  child: _MonthTile(
                    label: 'Diterima bulan ini',
                    value: formatAmount(month?.inn ?? 0, 'IDR'),
                    color: palette.success,
                    onTap: () => onStatNav('done', 'in'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Angka besar yang menghitung naik saat nilai berganti (ganti rentang).
class _CountUpAmount extends StatelessWidget {
  const _CountUpAmount({required this.value, required this.style});

  final double value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) =>
          Text(formatAmount(animated, 'IDR'), style: style),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.icon,
    required this.color,
    required this.text,
    this.boldValue = false,
  });

  final IconData icon;
  final Color color;
  final String text;
  final bool boldValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 12.5,
            fontWeight: boldValue ? FontWeight.w700 : FontWeight.w600,
            color: boldValue ? color : theme.colorScheme.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _MonthTile extends StatelessWidget {
  const _MonthTile({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Pressable(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
