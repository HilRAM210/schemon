/// Sheet detail jadwal sesuai prototipe: identitas, kartu nominal, baris info,
/// progres tenor, catatan, dan empat riwayat terakhir.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/entries_controller.dart';
import '../../models/api_error.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../models/history_item.dart';
import '../../utils/date_helper.dart';
import '../../utils/formatters.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_toast.dart';
import '../widgets/status_chip.dart';
import '../widgets/type_icon.dart';
import 'entry_form_sheet.dart';

/// Buka sheet detail jadwal. Tombol Edit dan Hapus membuka sheet kedua
/// **menumpuk di atas** sheet ini: batal/kembali berarti kembali ke detail,
/// tersimpan/terhapus berarti keduanya tertutup.
Future<void> showEntryDetailSheet(
  BuildContext context, {
  required EntriesController controller,
  required Entry entry,
}) {
  return showAppBottomSheet<void>(
    context: context,
    title: 'Detail Jadwal',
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
                  _deleteEntry(context, sheetContext, controller, entry),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AppButton(
              label: 'Edit',
              icon: Icons.edit_outlined,
              onPressed: () => _editEntry(sheetContext, controller, entry),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Form edit muncul di atas detail; simpan berarti tutup keduanya.
Future<void> _editEntry(
  BuildContext sheetContext,
  EntriesController controller,
  Entry entry,
) async {
  final saved = await showEntryFormSheet(
    sheetContext,
    controller: controller,
    entry: entry,
  );
  if (saved && sheetContext.mounted) {
    Navigator.of(sheetContext).pop();
  }
}

/// Konfirmasi hapus muncul di atas detail; hapus berarti tutup keduanya.
Future<void> _deleteEntry(
  BuildContext rootContext,
  BuildContext sheetContext,
  EntriesController controller,
  Entry entry,
) async {
  final confirmed = await showAppBottomSheet<bool>(
    context: sheetContext,
    title: 'Hapus jadwal ini?',
    subtitle: '“${entry.name}” beserta riwayatnya akan dihapus permanen.',
    builder: (_) => const Text(
      'Tindakan ini tidak dapat diurungkan. Pastikan jadwal yang benar '
      'sebelum menghapus.',
    ),
    footer: Builder(
      builder: (confirmContext) => Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Batal',
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.pop(confirmContext, false),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AppButton(
              label: 'Hapus',
              variant: AppButtonVariant.dangerSolid,
              onPressed: () => Navigator.pop(confirmContext, true),
            ),
          ),
        ],
      ),
    ),
  );
  if (confirmed != true) return;
  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
  try {
    await controller.deleteEntry(entry.id);
    if (rootContext.mounted) showAppToast(rootContext, 'Jadwal dihapus.');
  } on ApiException catch (error) {
    if (rootContext.mounted) {
      showAppToast(rootContext, error.message, long: true);
    }
  } catch (_) {
    if (rootContext.mounted) {
      showAppToast(rootContext, 'Jadwal gagal dihapus. Coba lagi.', long: true);
    }
  }
}

class _EntryDetails extends StatefulWidget {
  const _EntryDetails({required this.entry, required this.controller});

  final Entry entry;
  final EntriesController controller;

  @override
  State<_EntryDetails> createState() => _EntryDetailsState();
}

class _EntryDetailsState extends State<_EntryDetails> {
  List<HistoryItem>? _history;
  Object? _historyError;

  Entry get entry => widget.entry;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      _history = await widget.controller.fetchRecentHistory(entry.id);
    } catch (error) {
      _historyError = error;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final usdRate = Get.find<AuthController>().user.value?.usdRate ?? 0;
    final lastPaid = (entry.status == EntryStatus.done || _history == null)
        ? null
        : _history!.firstOrNull;

    return ListView(
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            TypeIcon.fromSummary(entry.type, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _TypeTag(
                        label: entry.type.name,
                        color: TypeColor.fromWire(entry.type.color),
                      ),
                      const SizedBox(width: 6),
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
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.direction == Direction.income ? 'Nominal diterima' : 'Nominal'}'
                  '${entry.mode == EntryMode.estimate ? ' (estimasi)' : ''}'
                  '${entry.mode == EntryMode.open ? ' (terbuka)' : ''}',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                entry.mode == EntryMode.open && entry.amount == 0
                    ? Text(
                        'Diisi saat selesai',
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: 18,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    : Text(
                        '${entry.mode == EntryMode.estimate ? '± ' : ''}'
                        '${formatAmount(entry.amount, entry.currency.wire)}',
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: entry.direction == Direction.income
                              ? palette.success
                              : theme.colorScheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                if (entry.currency == Currency.usd) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Setara ${formatAmount(entry.amount * usdRate, 'IDR')} '
                    '(kurs ${formatAmount(usdRate, 'IDR')} per \$1)',
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatLongDate(entry.dueDate),
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 24),
                  child: Text(
                    _relativeLabel,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _relativeColor(theme, palette),
                    ),
                  ),
                ),
                if (lastPaid != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 16,
                        color: palette.success,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Terakhir ${lastPaid.direction == Direction.income ? 'diterima' : 'dibayar'} '
                        '${formatLongDate(lastPaid.date)}',
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: palette.success,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoRow(
                icon: entry.exec == Exec.auto
                    ? Icons.bolt
                    : Icons.pan_tool_alt_outlined,
                spans: [
                  TextSpan(
                    text: entry.exec == Exec.auto ? 'Dicatat ' : 'Ditandai ',
                  ),
                  TextSpan(
                    text: entry.exec == Exec.auto ? 'otomatis' : 'manual',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (entry.exec == Exec.manual)
                    const TextSpan(text: ' olehmu'),
                ],
              ),
              _InfoRow(
                icon: Icons.repeat,
                spans: [
                  if (entry.repeat) ...[
                    const TextSpan(text: 'Berulang setiap '),
                    TextSpan(
                      text: repeatLabel(
                        entry.unit,
                        entry.every,
                      ).replaceFirst('setiap ', ''),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ] else
                    const TextSpan(text: 'Sekali saja'),
                ],
              ),
              _InfoRow(
                icon: entry.rem.isEmpty
                    ? Icons.notifications_none
                    : Icons.notifications_active_outlined,
                spans: [
                  if (entry.rem.isEmpty)
                    const TextSpan(text: 'Tanpa pengingat')
                  else ...[
                    const TextSpan(text: 'Pengingat '),
                    TextSpan(
                      text: remLabel(entry.rem),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ],
              ),
              _InfoRow(
                icon: entry.direction == Direction.income
                    ? Icons.south_east
                    : Icons.north_east,
                textColor: entry.direction == Direction.income
                    ? palette.success
                    : null,
                spans: [
                  TextSpan(
                    text: entry.direction == Direction.income
                        ? 'Pemasukan'
                        : 'Pengeluaran',
                  ),
                ],
              ),
            ],
          ),
        ),
        if (entry.tenorTotal != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Progres',
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Text(
                        '${entry.paidCount} dari ${entry.tenorTotal} periode',
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: entry.paidCount / entry.tenorTotal!,
                      minHeight: 8,
                      backgroundColor: theme.colorScheme.outlineVariant
                          .withValues(alpha: 0.6),
                    ),
                  ),
                  if (entry.mode != EntryMode.open &&
                      entry.paidCount < entry.tenorTotal!) ...[
                    const SizedBox(height: 8),
                    Text.rich(
                      TextSpan(
                        text: 'Sisa pembayaran ',
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        children: [
                          TextSpan(
                            text: formatAmount(
                              entry.amount *
                                  (entry.tenorTotal! - entry.paidCount),
                              entry.currency.wire,
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (entry.notes?.isNotEmpty == true) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.base,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.line),
            ),
            child: Text(
              entry.notes!,
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 13.5,
                height: 1.5,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _buildHistory(theme, textTheme, palette),
      ],
    );
  }

  String get _relativeLabel {
    if (entry.status == EntryStatus.done) {
      return entry.stopped != null ? 'Dihentikan' : 'Selesai';
    }
    return relativeDueLabel(entry.dueDate);
  }

  Color _relativeColor(ThemeData theme, Palette palette) {
    if (entry.status == EntryStatus.done) {
      return theme.colorScheme.onSurfaceVariant;
    }
    if (entry.status == EntryStatus.overdue) return palette.danger;
    if (entry.status == EntryStatus.today || entry.status == EntryStatus.soon) {
      return palette.accent;
    }
    return theme.colorScheme.onSurfaceVariant;
  }

  Widget _buildHistory(ThemeData theme, TextTheme textTheme, Palette palette) {
    final error = _historyError;
    if (error != null) {
      final message = error is ApiException
          ? error.message
          : 'Riwayat belum dapat dimuat.';
      return Text(
        message,
        style: textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
      );
    }
    final history = _history;
    if (history == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: LinearProgressIndicator(),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RIWAYAT',
          style: textTheme.bodySmall?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        for (final (index, item) in history.indexed) ...[
          if (index > 0)
            Divider(
              height: 1,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: palette.success.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.check, size: 14, color: palette.success),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatDayDate(item.date),
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        'Periode ${formatShortDate(item.date)}'
                        '${item.auto ? ', otomatis' : ''}',
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatAmount(item.amount, item.currency.wire),
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _TypeTag extends StatelessWidget {
  const _TypeTag({required this.label, required this.color});

  final String label;
  final TypeColor color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = AppColors.typeColor(color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: tint,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.spans, this.textColor});

  final IconData icon;
  final List<InlineSpan> spans;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13.5,
                  color: textColor ?? theme.colorScheme.onSurface,
                ),
                children: spans,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
