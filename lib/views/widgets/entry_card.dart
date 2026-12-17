/// Kartu jadwal sesuai prototipe, dipakai di daftar Jadwal dan Beranda.
///
/// Kolom kanan berisi nominal dan chip status; di grup tanggal chip status
/// disembunyikan untuk Terlambat/Hari ini dan diganti chip "Otomatis" bila
/// jadwal tercatat otomatis. Kartu dianimasikan masuk (fadeUp) dan berkilat
/// hijau sesaat saat baru disimpan (flash).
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
import 'type_icon.dart';

class EntryCard extends StatefulWidget {
  const EntryCard({
    super.key,
    required this.entry,
    this.onTap,
    this.index = 0,
    this.hideChip = false,
    this.hideDate = false,
    this.flash = false,
  });

  final Entry entry;
  final VoidCallback? onTap;

  /// Urutan kartu untuk animasi masuk berjenjang.
  final int index;

  /// Sembunyikan chip status Terlambat/Hari ini (dipakai di grup tanggal,
  /// yang sudah menampilkan tanggal di header). Segera/Terjadwal selalu
  /// tanpa chip.
  final bool hideChip;

  /// Sembunyikan tanggal di sub-baris (grup "Terlambat" sudah menampilkan
  /// tanggal di header).
  final bool hideDate;

  /// Kilat hijau sesaat (1,3 detik) untuk jadwal yang baru disimpan.
  final bool flash;

  @override
  State<EntryCard> createState() => _EntryCardState();
}

class _EntryCardState extends State<EntryCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void initState() {
    super.initState();
    if (widget.flash) _play();
  }

  @override
  void didUpdateWidget(EntryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.flash && !oldWidget.flash) _play();
  }

  void _play() {
    _flash.value = 1;
    _flash.reverse();
  }

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final isOpen =
        widget.entry.mode == EntryMode.open && widget.entry.amount == 0;
    final overdue =
        widget.entry.status == EntryStatus.overdue &&
        widget.entry.stopped == null;
    final done = widget.entry.status == EntryStatus.done;

    // Chip status hanya untuk Terlambat, Hari ini, dan Selesai/Lunas.
    final chipHidden =
        widget.entry.status == EntryStatus.soon ||
        widget.entry.status == EntryStatus.upcoming ||
        (widget.hideChip &&
            (widget.entry.status == EntryStatus.overdue ||
                widget.entry.status == EntryStatus.today));

    // Jadwal tercatat otomatis: Tetap, pencatatan otomatis, ada nominal.
    final canAuto =
        widget.entry.exec == Exec.auto &&
        widget.entry.mode == EntryMode.fixed &&
        widget.entry.amount > 0 &&
        widget.entry.stopped == null;

    return FadeUp(
      index: widget.index,
      child: Pressable(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _flash,
          builder: (context, child) {
            final rawT = _flash.value;
            final t = rawT.isFinite
                ? Curves.easeOut.transform(rawT.clamp(0.0, 1.0))
                : 0.0;
            // Border dengan warna berbeda per sisi tidak boleh digabung dengan
            // borderRadius langsung di BoxDecoration (paint-nya gagal diam-
            // diam di release), jadi pembulatan sudut dipisah lewat ClipRRect.
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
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
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Color.lerp(
                      palette.surface,
                      palette.success.withValues(alpha: 0.22),
                      t,
                    ),
                    border: Border(
                      left: BorderSide(
                        color:
                            Color.lerp(
                              overdue ? palette.danger : palette.line,
                              palette.success.withValues(alpha: 0.5),
                              t,
                            ) ??
                            palette.line,
                        width: overdue ? 3 : 1,
                      ),
                      top: BorderSide(
                        color:
                            Color.lerp(
                              palette.line,
                              palette.success.withValues(alpha: 0.5),
                              t,
                            ) ??
                            palette.line,
                      ),
                      right: BorderSide(
                        color:
                            Color.lerp(
                              palette.line,
                              palette.success.withValues(alpha: 0.5),
                              t,
                            ) ??
                            palette.line,
                      ),
                      bottom: BorderSide(
                        color:
                            Color.lerp(
                              palette.line,
                              palette.success.withValues(alpha: 0.5),
                              t,
                            ) ??
                            palette.line,
                      ),
                    ),
                  ),
                  child: child,
                ),
              ),
            );
          },
          child: Opacity(
            opacity: done ? 0.7 : 1,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  TypeIcon.fromSummary(widget.entry.type, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: done
                                ? theme.colorScheme.onSurfaceVariant
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        _MetaRow(
                          entry: widget.entry,
                          hideDate: widget.hideDate,
                          canAuto: canAuto,
                          chipHidden: chipHidden,
                        ),
                        if (widget.entry.tenorTotal != null) ...[
                          const SizedBox(height: 6),
                          _TenorBar(
                            progress:
                                widget.entry.paidCount /
                                widget.entry.tenorTotal!,
                            label:
                                '${widget.entry.paidCount}/${widget.entry.tenorTotal}',
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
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
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: AmountText(
                                  amount: widget.entry.amount,
                                  currency: widget.entry.currency,
                                  direction: widget.entry.direction,
                                  signed: false,
                                  prefix:
                                      widget.entry.mode == EntryMode.estimate
                                      ? '±'
                                      : null,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                        const SizedBox(height: 6),
                        if (chipHidden)
                          canAuto
                              ? const StatusChip(kind: StatusChipKind.auto)
                              : const SizedBox.shrink()
                        else
                          widget.entry.stopped != null
                              ? const StatusChip(kind: StatusChipKind.stopped)
                              : StatusChip.fromStatus(
                                  widget.entry.status,
                                  tenor: widget.entry.tenorTotal != null,
                                ),
                      ],
                    ),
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

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.entry,
    required this.hideDate,
    required this.canAuto,
    required this.chipHidden,
  });

  final Entry entry;
  final bool hideDate;
  final bool canAuto;
  final bool chipHidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metaStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12.5,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Row(
      children: [
        if (!hideDate) ...[
          Icon(
            Icons.calendar_today_outlined,
            size: 12,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              formatDayDate(entry.dueDate),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: metaStyle,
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
            entry.type.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: metaStyle,
          ),
        ),
        // Label otomatis inline hanya saat chip status sedang tampil; saat
        // chip tersembunyi, label "Otomatis" tampil sebagai chip di kanan.
        if (canAuto && !chipHidden) ...[
          const SizedBox(width: 6),
          Icon(Icons.bolt, size: 12, color: theme.colorScheme.primary),
          const SizedBox(width: 1),
          Flexible(
            child: Text(
              'Otomatis',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: metaStyle?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _TenorBar extends StatelessWidget {
  const _TenorBar({required this.progress, required this.label});

  final double progress;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            width: 56,
            height: 4,
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              backgroundColor: theme.colorScheme.outlineVariant.withValues(
                alpha: 0.6,
              ),
              color: theme.colorScheme.primary,
              minHeight: 4,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
