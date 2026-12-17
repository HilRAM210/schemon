/// Sheet detail jadwal sesuai prototipe: identitas, kartu nominal, baris info,
/// progres tenor, catatan, empat riwayat terakhir, dan aksi Fase 3 (bayar,
/// bayar sekaligus, lewati, hentikan, aktifkan, otomatis, edit, hapus).
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/entries_controller.dart';
import '../../controllers/entry_actions_controller.dart';
import '../../models/action_result.dart';
import '../../models/api_error.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../models/history_item.dart';
import '../../utils/amount_input.dart';
import '../../utils/date_helper.dart';
import '../../utils/formatters.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_date_field.dart';
import '../widgets/app_switch.dart';
import '../widgets/app_toast.dart';
import '../widgets/confirm_sheet.dart';
import '../widgets/money_field.dart';
import '../widgets/status_chip.dart';
import '../widgets/type_icon.dart';
import 'entry_form_sheet.dart';
import 'entry_history_sheet.dart';
import 'entry_multi_pay_sheet.dart';
import '../../utils/app_haptics.dart';

/// Buka sheet detail jadwal. Aksi yang membuka sheet lain (edit, bayar
/// sekaligus, detail riwayat) menumpuk di atas sheet ini; area bayar dan
/// tombol aksi berada di footer sticky seperti prototipe.
Future<void> showEntryDetailSheet(
  BuildContext context, {
  required EntriesController controller,
  required Entry entry,
}) {
  final actions = Get.find<EntryActionsController>();
  final detailsKey = GlobalKey<_EntryDetailsState>();
  final tick = ValueNotifier<int>(0);
  return showAppBottomSheet<void>(
    context: context,
    title: 'Detail Jadwal',
    builder: (_) => _EntryDetails(
      key: detailsKey,
      entry: entry,
      controller: controller,
      actions: actions,
      rootContext: context,
      tick: tick,
    ),
    footer: Builder(
      builder: (sheetContext) => ValueListenableBuilder<int>(
        valueListenable: tick,
        builder: (_, _, _) {
          final state = detailsKey.currentState;
          if (state == null) return const SizedBox.shrink();
          return state.buildActions(sheetContext);
        },
      ),
    ),
  );
}

class _EntryDetails extends StatefulWidget {
  const _EntryDetails({
    super.key,
    required this.entry,
    required this.controller,
    required this.actions,
    required this.rootContext,
    required this.tick,
  });

  final Entry entry;
  final EntriesController controller;
  final EntryActionsController actions;
  final BuildContext rootContext;

  /// Penanda perubahan state untuk membangun ulang footer sheet.
  final ValueNotifier<int> tick;

  @override
  State<_EntryDetails> createState() => _EntryDetailsState();
}

class _EntryDetailsState extends State<_EntryDetails> {
  late Entry _entry = widget.entry;
  List<HistoryItem>? _history;
  Object? _historyError;
  bool _busy = false;

  /// Aksi yang sedang berjalan (mis. 'pay', 'skip'); agar spinner tampil di
  /// tombol yang benar-benar ditekan, bukan di tombol bayar.
  String? _busyAction;
  String? _actionError;
  bool _payFormOpen = false;
  bool _payInvalid = false;
  final _payAmount = TextEditingController();
  final _payFocus = FocusNode();
  late DateTime _resumeDate = dateOnly(DateTime.now());
  bool _resumeInvalid = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  /// Setiap perubahan state memberi tahu footer sheet untuk ikut membangun
  /// ulang (footer berada di luar subtree widget ini).
  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    widget.tick.value++;
  }

  @override
  void dispose() {
    _payAmount.dispose();
    _payFocus.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final result = await widget.actions.fetchHistory(_entry.id);
      _history = result.items.take(4).toList(growable: false);
      _historyError = null;
    } catch (error) {
      _historyError = error;
    }
    if (mounted) setState(() {});
  }

  void _retryHistory() {
    setState(() {
      _history = null;
      _historyError = null;
    });
    _loadHistory();
  }

  bool get _canPay => !_entry.completed;

  String get _verb =>
      _entry.direction == Direction.income ? 'diterima' : 'dibayar';

  String get _payLabel => _entry.direction == Direction.income
      ? 'Tandai Diterima'
      : 'Tandai Dibayar';

  String get _payAskLabel => _entry.direction == Direction.income
      ? 'Catat Penerimaan'
      : 'Catat Pembayaran';

  void _toast(String message) {
    if (!mounted) return;
    showAppToast(context, message);
  }

  Future<void> _toggleAuto(bool value) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyAction = 'auto';
      _actionError = null;
    });
    try {
      final result = await widget.actions.setAuto(
        _entry,
        value ? Exec.auto : Exec.manual,
      );
      if (!mounted) return;
      setState(() => _entry = result.entry);
      _toast(result.message);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _actionError = error.message);
        _toast(error.message);
      }
    } catch (_) {
      if (mounted) {
        const message = 'Terjadi kesalahan. Coba lagi.';
        setState(() => _actionError = message);
        _toast(message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startPay() async {
    if (_busy) return;
    if (_entry.mode == EntryMode.fixed) {
      await _pay();
      return;
    }
    setState(() {
      _payFormOpen = true;
      _payInvalid = false;
      _actionError = null;
      _payAmount.text = formatAmountInput(_entry.amount, _entry.currency);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _payFocus.requestFocus();
    });
  }

  void _cancelPayForm() {
    FocusScope.of(context).unfocus();
    setState(() {
      _payFormOpen = false;
      _payInvalid = false;
      _actionError = null;
    });
  }

  Future<void> _confirmPay() async {
    final amount = parseAmountInput(_payAmount.text, _entry.currency);
    if (amount <= 0) {
      AppHaptics.error();
      setState(() {
        _payInvalid = true;
        _actionError = 'Nominal wajib diisi.';
      });
      return;
    }
    await _pay(amount: amount);
  }

  Future<void> _pay({double? amount}) async {
    await _perform(
      () => widget.actions.pay(
        _entry,
        amount: _entry.mode == EntryMode.fixed ? null : amount,
      ),
      tag: 'pay',
      undo: (result) => widget.actions.undoPay(result),
    );
  }

  Future<void> _skip() async {
    if (_busy) return;
    final next = _entry.nextDueDate;
    final confirmed = await showConfirmSheet(
      context,
      title: 'Lewati periode ini?',
      message:
          'Periode ${formatShortDate(_entry.dueDate)} tidak dihitung dan '
          'tidak masuk riwayat. Jadwal lanjut ke ${formatShortDate(next)}. '
          'Bisa diurungkan.',
      okLabel: 'Lewati',
    );
    if (!confirmed || !mounted) return;
    await _perform(
      () => widget.actions.skip(_entry),
      tag: 'skip',
      undo: (result) async =>
          (await widget.actions.undoSkip(result.entry)).message,
    );
  }

  Future<void> _stop() async {
    if (_busy) return;
    final today = dateOnly(DateTime.now());
    final late = dateOnly(_entry.dueDate).isBefore(today);
    bool? keepOverdue;
    if (late) {
      final choice = await showAppBottomSheet<bool>(
        context: context,
        title: 'Hentikan jadwal ini?',
        builder: (sheetContext) => Text(
          'Ada periode yang sudah lewat dan belum ditandai. Mau tetap '
          'ditagih atau dibatalkan? Riwayat tetap tersimpan.',
          style: Theme.of(sheetContext).textTheme.bodyMedium
              ?.copyWith(height: 1.5),
        ),
        footer: Builder(
          builder: (sheetContext) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Batal',
                      variant: AppButtonVariant.ghost,
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Tetap tagih',
                      onPressed: () => Navigator.pop(sheetContext, true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AppButton(
                label: 'Batalkan tunggakan',
                variant: AppButtonVariant.danger,
                expanded: true,
                onPressed: () => Navigator.pop(sheetContext, false),
              ),
            ],
          ),
        ),
      );
      if (choice == null || !mounted) return;
      keepOverdue = choice;
    } else {
      final confirmed = await showConfirmSheet(
        context,
        title: 'Hentikan jadwal ini?',
        message:
            'Tidak ada pengingat atau catatan otomatis lagi. Riwayat tetap '
            'tersimpan.',
        okLabel: 'Hentikan',
      );
      if (!confirmed || !mounted) return;
      keepOverdue = null;
    }
    if (!mounted) return;
    await _perform(
      () => widget.actions.stop(_entry, keepOverdue: keepOverdue),
      tag: 'stop',
      // "Batalkan tunggakan" membuat jadwal selesai dengan jatuh tempo lampau;
      // resume-nya butuh tanggal baru jadi mustahil diurungkan apa adanya.
      undo: keepOverdue == false
          ? null
          : (result) async =>
                (await widget.actions.undoStop(result.entry)).message,
    );
  }

  /// Perlu pilih jatuh tempo baru saat "Aktifkan" (lihat [Entry.needsResumeDate]).
  bool get _needsResumeDate => _entry.needsResumeDate(dateOnly(DateTime.now()));

  Future<void> _chooseResumeDate() async {
    final today = dateOnly(DateTime.now());
    final initial = _resumeDate.isBefore(today) ? today : _resumeDate;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
      helpText: 'Pilih jatuh tempo baru',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (selected != null && mounted) {
      setState(() {
        _resumeDate = dateOnly(selected);
        _resumeInvalid = false;
        _actionError = null;
      });
    }
  }

  Future<void> _resume() async {
    if (_busy) return;
    final today = dateOnly(DateTime.now());
    final needsDate = _entry.needsResumeDate(today);
    if (needsDate && _resumeDate.isBefore(today)) {
      AppHaptics.error();
      setState(() => _resumeInvalid = true);
      _toast('Pilih tanggal hari ini atau setelahnya');
      return;
    }
    await _perform(
      () => widget.actions.resume(
        _entry,
        dueDate: needsDate ? _resumeDate : null,
      ),
      tag: 'resume',
    );
  }

  Future<void> _openMultiPay() async {
    if (_busy) return;
    final result = await showEntryMultiPaySheet(
      context,
      entry: _entry,
      actions: widget.actions,
    );
    if (result == null || !mounted) return;
    AppHaptics.success();
    final rootContext = widget.rootContext;
    Navigator.of(context).pop();
    if (!rootContext.mounted) return;
    _showUndoToast(
      rootContext,
      result.message,
      () => widget.actions.undoPay(result),
    );
  }

  Future<void> _openHistory(HistoryItem item) async {
    if (_busy || item.id == null) return;
    final outcome = await showEntryHistorySheet(
      context,
      entry: _entry,
      item: item,
      actions: widget.actions,
    );
    if (outcome == null || !mounted) return;
    // Kembali ke detail jadwal dengan data terbaru (sheet ini tetap terbuka).
    setState(() {
      if (outcome.entry != null) _entry = outcome.entry!;
    });
    _loadHistory();
    _toast(outcome.message);
  }

  /// Batalkan catatan otomatis terbaru langsung dari baris riwayat
  /// (sama dengan Detail Riwayat -> Batalkan, seperti prototipe).
  Future<void> _quickRevert(HistoryItem item) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyAction = 'revert';
      _actionError = null;
    });
    try {
      final result = await widget.actions.deleteHistory(item);
      if (!mounted) return;
      setState(() {
        if (result.entry != null) _entry = result.entry!;
        _busy = false;
      });
      _loadHistory();
      AppHaptics.warning();
      _toast(result.message);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _actionError = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _actionError = 'Terjadi kesalahan. Coba lagi.';
        });
      }
    }
  }

  Future<void> _edit() async {
    if (_busy) return;
    final saved = await showEntryFormSheet(
      context,
      controller: widget.controller,
      entry: _entry,
    );
    if (saved && mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmDelete() async {
    if (_busy) return;
    final confirmed = await showAppBottomSheet<bool>(
      context: context,
      title: 'Hapus jadwal ini?',
      subtitle: '“${_entry.name}” beserta riwayatnya akan dihapus.',
      builder: (_) => const Text(
        'Bisa diurungkan tepat setelahnya. Setelah jendela pengembalian '
        'selesai, data dibuang permanen.',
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
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _busyAction = 'delete';
      _actionError = null;
    });
    try {
      final result = await widget.controller.deleteEntry(_entry.id);
      AppHaptics.warning();
      if (!mounted) return;
      final rootContext = widget.rootContext;
      final entryId = _entry.id;
      Navigator.of(context).pop();
      if (!rootContext.mounted) return;
      _showUndoToast(rootContext, result.message, () async {
        final restored = await widget.controller.restoreEntry(entryId);
        return restored.message;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _actionError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _actionError = 'Jadwal gagal dihapus. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Jalankan aksi yang menutup sheet detail saat sukses, lalu tampilkan
  /// toast pesan API (dengan "Urungkan" bila [undo] tersedia).
  Future<void> _perform(
    Future<ActionResult> Function() action, {
    required String tag,
    Future<String?> Function(ActionResult result)? undo,
  }) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _busyAction = tag;
      _actionError = null;
    });
    try {
      final result = await action();
      if (tag == 'pay') {
        AppHaptics.success();
      } else if (tag == 'delete') {
        AppHaptics.warning();
      }
      if (!mounted) return;
      final rootContext = widget.rootContext;
      Navigator.of(context).pop();
      if (!rootContext.mounted) return;
      if (undo == null) {
        showAppToast(rootContext, result.message);
      } else {
        _showUndoToast(rootContext, result.message, () => undo(result));
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _actionError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _actionError = 'Terjadi kesalahan. Coba lagi.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyAction = null;
        });
      }
    }
  }

  void _showUndoToast(
    BuildContext rootContext,
    String message,
    Future<String?> Function() runUndo,
  ) {
    showAppToast(
      rootContext,
      message,
      actionLabel: 'Urungkan',
      long: true,
      onAction: () async {
        try {
          final undoMessage = await runUndo();
          if (rootContext.mounted) {
            showAppToast(rootContext, undoMessage ?? 'Dipulihkan.');
          }
        } on ApiException catch (error) {
          if (rootContext.mounted) {
            showAppToast(rootContext, error.message, long: true);
          }
        } catch (_) {
          if (rootContext.mounted) {
            showAppToast(
              rootContext,
              'Gagal mengurungkan. Coba lagi.',
              long: true,
            );
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final usdRate = Get.find<AuthController>().user.value?.usdRate ?? 0;
    final lastPaid = (_entry.status == EntryStatus.done || _history == null)
        ? null
        : _history!.firstOrNull;

    return ListView(
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            TypeIcon.fromSummary(_entry.type, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _entry.name,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: _TypeTag(
                          label: _entry.type.name,
                          color: TypeColor.fromWire(_entry.type.color),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _entry.stopped != null
                          ? const StatusChip(kind: StatusChipKind.stopped)
                          : StatusChip.fromStatus(
                              _entry.status,
                              tenor: _entry.tenorTotal != null,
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
                  '${_entry.direction == Direction.income ? 'Nominal diterima' : 'Nominal'}'
                  '${_entry.mode == EntryMode.estimate ? ' (estimasi)' : ''}'
                  '${_entry.mode == EntryMode.open ? ' (terbuka)' : ''}',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                _entry.mode == EntryMode.open && _entry.amount == 0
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
                        '${_entry.mode == EntryMode.estimate ? '± ' : ''}'
                        '${formatAmount(_entry.amount, _entry.currency.wire)}',
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: _entry.direction == Direction.income
                              ? palette.success
                              : theme.colorScheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                if (_entry.currency == Currency.usd) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Setara ${formatAmount(_entry.amount * usdRate, 'IDR')} '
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
                    Expanded(
                      child: Text(
                        formatLongDate(_entry.dueDate),
                        style: textTheme.bodyMedium?.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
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
                      Expanded(
                        child: Text(
                          'Terakhir ${lastPaid.direction == Direction.income ? 'diterima' : 'dibayar'} '
                          '${formatLongDate(lastPaid.date)}',
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: palette.success,
                          ),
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
                icon: _entry.canAutoRun
                    ? Icons.bolt
                    : Icons.pan_tool_alt_outlined,
                trailing: _entry.canToggleAuto
                    ? AppSwitch(
                        value: _entry.exec == Exec.auto,
                        onChanged: _busy ? null : _toggleAuto,
                      )
                    : null,
                spans: [
                  TextSpan(text: _entry.canAutoRun ? 'Dicatat ' : 'Ditandai '),
                  TextSpan(
                    text: _entry.canAutoRun ? 'otomatis' : 'manual',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (!_entry.canAutoRun) const TextSpan(text: ' olehmu'),
                ],
              ),
              _InfoRow(
                icon: Icons.repeat,
                spans: [
                  if (_entry.repeat) ...[
                    const TextSpan(text: 'Berulang setiap '),
                    TextSpan(
                      text: repeatLabel(
                        _entry.unit,
                        _entry.every,
                      ).replaceFirst('setiap ', ''),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ] else
                    const TextSpan(text: 'Sekali saja'),
                ],
              ),
              _InfoRow(
                icon: _entry.rem.isEmpty
                    ? Icons.notifications_none
                    : Icons.notifications_active_outlined,
                spans: [
                  if (_entry.rem.isEmpty)
                    const TextSpan(text: 'Tanpa pengingat')
                  else ...[
                    const TextSpan(text: 'Pengingat '),
                    TextSpan(
                      text: remLabel(_entry.rem),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ],
              ),
              _InfoRow(
                icon: _entry.direction == Direction.income
                    ? Icons.south_east
                    : Icons.north_east,
                textColor: _entry.direction == Direction.income
                    ? palette.success
                    : null,
                spans: [
                  TextSpan(
                    text: _entry.direction == Direction.income
                        ? 'Pemasukan'
                        : 'Pengeluaran',
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_entry.tenorTotal != null) ...[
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
                        '${_entry.paidCount} dari ${_entry.tenorTotal} periode',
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
                      value: _entry.paidCount / _entry.tenorTotal!,
                      minHeight: 8,
                      backgroundColor: theme.colorScheme.outlineVariant
                          .withValues(alpha: 0.6),
                    ),
                  ),
                  if (_entry.mode != EntryMode.open &&
                      _entry.paidCount < _entry.tenorTotal!) ...[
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
                              _entry.amount *
                                  (_entry.tenorTotal! - _entry.paidCount),
                              _entry.currency.wire,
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
        if (_entry.notes?.isNotEmpty == true) ...[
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
              _entry.notes!,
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
    if (_entry.status == EntryStatus.done) {
      return _entry.stopped != null ? 'Dihentikan' : 'Selesai';
    }
    return relativeDueLabel(_entry.dueDate);
  }

  Color _relativeColor(ThemeData theme, Palette palette) {
    if (_entry.status == EntryStatus.done) {
      return theme.colorScheme.onSurfaceVariant;
    }
    if (_entry.status == EntryStatus.overdue) return palette.danger;
    if (_entry.status == EntryStatus.today ||
        _entry.status == EntryStatus.soon) {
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
      return Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _retryHistory,
            child: const Text('Coba lagi'),
          ),
        ],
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
        if (history.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Belum ada riwayat.',
              style: textTheme.bodySmall?.copyWith(
                fontSize: 12.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final (index, item) in history.indexed) ...[
            if (index > 0)
              Divider(
                height: 1,
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
              ),
            _historyRow(theme, textTheme, palette, item),
          ],
        // Periode yang dilewati, maksimal 2 baris seperti prototipe.
        for (final (index, skip) in _entry.skips.take(2).indexed) ...[
          if (history.isNotEmpty || index > 0)
            Divider(
              height: 1,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),
          _skipRow(theme, textTheme, palette, skip, index),
        ],
      ],
    );
  }

  Widget _skipRow(
    ThemeData theme,
    TextTheme textTheme,
    Palette palette,
    EntrySkip skip,
    int index,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: palette.line.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.skip_next_outlined, size: 14, color: palette.sub),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dilewati',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Periode ${formatShortDate(skip.period)}',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (index == 0 && _entry.canUndoSkip)
            TextButton(
              onPressed: _busy ? null : _undoSkip,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Batalkan',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }

  /// Kembalikan periode yang dilewati; detail tetap terbuka dengan data baru.
  Future<void> _undoSkip() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyAction = 'unskip';
      _actionError = null;
    });
    try {
      final result = await widget.actions.undoSkip(_entry);
      if (!mounted) return;
      setState(() {
        _entry = result.entry;
        _busy = false;
      });
      _loadHistory();
      AppHaptics.warning();
      _toast(result.message);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _actionError = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _actionError = 'Terjadi kesalahan. Coba lagi.';
        });
      }
    }
  }

  Widget _historyRow(
    ThemeData theme,
    TextTheme textTheme,
    Palette palette,
    HistoryItem item,
  ) {
    final row = Padding(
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
                  'Periode ${formatShortDate(item.forPeriod ?? item.date)}'
                  '${item.auto ? ', otomatis' : ''}',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (item.auto && item.last && item.id != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: TextButton(
                onPressed: _busy ? null : () => _quickRevert(item),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Batalkan',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatAmount(item.amount, item.currency.wire),
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (item.id == null) return row;
    return InkWell(
      onTap: _busy ? null : () => _openHistory(item),
      borderRadius: BorderRadius.circular(10),
      child: row,
    );
  }

  /// Konten footer sheet: area bayar (atau form bayar), tanggal aktifkan
  /// lagi, catatan tunggakan, dan baris tombol aksi.
  Widget buildActions(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final tiles = <Widget>[
      if (_entry.tenorTotal != null && !_entry.completed)
        _ActionTile(
          icon: Icons.layers_outlined,
          label: 'Bayar sekaligus',
          tone: _ActionTone.soft,
          onTap: _busy ? null : _openMultiPay,
        ),
      if (_entry.canSkip)
        _ActionTile(
          icon: Icons.skip_next_outlined,
          label: 'Lewati',
          tone: _ActionTone.ghost,
          loading: _busyAction == 'skip',
          onTap: _busy ? null : _skip,
        ),
      if (_entry.stopped != null)
        _ActionTile(
          icon: Icons.rotate_left,
          label: 'Aktifkan',
          tone: _ActionTone.ghost,
          loading: _busyAction == 'resume',
          onTap: _busy ? null : _resume,
        )
      else if (_entry.canSkip)
        _ActionTile(
          icon: Icons.stop_circle_outlined,
          label: 'Hentikan',
          tone: _ActionTone.ghost,
          loading: _busyAction == 'stop',
          onTap: _busy ? null : _stop,
        ),
      _ActionTile(
        icon: Icons.edit_outlined,
        label: 'Edit',
        tone: _ActionTone.soft,
        onTap: _busy ? null : _edit,
      ),
      _ActionTile(
        icon: Icons.delete_outline,
        label: 'Hapus',
        tone: _ActionTone.danger,
        loading: _busyAction == 'delete',
        onTap: _busy ? null : _confirmDelete,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPayArea(theme, textTheme, palette),
        if (_entry.stopped != null && _needsResumeDate) ...[
          const SizedBox(height: 12),
          AppDateField(
            label: 'Jatuh tempo kalau diaktifkan lagi',
            value: _resumeDate,
            hasError: _resumeInvalid,
            enabled: !_busy,
            onTap: _chooseResumeDate,
          ),
        ],
        if (_entry.stopped != null && !_needsResumeDate) ...[
          const SizedBox(height: 10),
          Text(
            _entry.completed
                ? 'Dihentikan. Kalau diaktifkan lagi, jatuh tempo tetap '
                      '${formatShortDate(_entry.dueDate)}.'
                : 'Dihentikan. Tinggal tunggakan yang perlu diselesaikan.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            for (final (index, tile) in tiles.indexed) ...[
              if (index > 0) const SizedBox(width: 8),
              Expanded(child: tile),
            ],
          ],
        ),
        if (_actionError != null) ...[
          const SizedBox(height: 10),
          Text(
            _actionError!,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPayArea(ThemeData theme, TextTheme textTheme, Palette palette) {
    if (_entry.willAutoRun) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.primarySoft.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bolt, size: 16, color: palette.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Tercatat otomatis pada ${formatGroupDate(_entry.dueDate)}',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: palette.primary,
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (!_canPay) {
      return Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: palette.success.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.celebration_outlined, size: 20, color: palette.success),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _entry.tenorTotal != null
                    ? 'Sudah lunas, selamat!'
                    : 'Sudah selesai',
                textAlign: TextAlign.center,
                style: textTheme.titleSmall?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: palette.success,
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (_payFormOpen && _entry.mode != EntryMode.fixed) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.primary.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Nominal yang $_verb',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  ' *',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            MoneyField(
              controller: _payAmount,
              focusNode: _payFocus,
              currency: _entry.currency,
              hasError: _payInvalid,
              fontSize: 17,
              onChanged: (_) => setState(() {
                _payInvalid = false;
                _actionError = null;
              }),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Batal',
                    variant: AppButtonVariant.ghost,
                    onPressed: _busy ? null : _cancelPayForm,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Simpan',
                    icon: Icons.check,
                    loading: _busyAction == 'pay',
                    onPressed: _confirmPay,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_entry.canAutoRun) ...[
          Text(
            'Periode ini perlu kamu tandai sendiri.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
        ],
        SizedBox(
          height: 50,
          child: AppButton(
            label: _entry.mode == EntryMode.fixed ? _payLabel : _payAskLabel,
            icon: _entry.mode == EntryMode.fixed
                ? Icons.check
                : Icons.edit_outlined,
            expanded: true,
            loading: _busy,
            onPressed: _startPay,
          ),
        ),
      ],
    );
  }
}

enum _ActionTone { soft, ghost, danger }

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.tone,
    required this.onTap,
    this.loading = false,
  });

  final IconData icon;
  final String label;
  final _ActionTone tone;
  final VoidCallback? onTap;

  /// Aksi tile ini sedang berjalan; ikon diganti spinner.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final (
      Color background,
      Color foreground,
      BorderSide side,
    ) = switch (tone) {
      _ActionTone.soft => (
        palette.line.withValues(alpha: 0.5),
        palette.ink,
        BorderSide.none,
      ),
      _ActionTone.ghost => (
        Colors.transparent,
        palette.sub,
        BorderSide(color: palette.line),
      ),
      _ActionTone.danger => (
        palette.danger.withValues(alpha: 0.10),
        palette.danger,
        BorderSide(color: palette.danger.withValues(alpha: 0.30)),
      ),
    };
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled || loading ? 1 : 0.5,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: side,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                loading
                    ? SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: foreground,
                        ),
                      )
                    : Icon(icon, size: 17, color: foreground),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 11.2,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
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
  const _InfoRow({
    required this.icon,
    required this.spans,
    this.textColor,
    this.trailing,
  });

  final IconData icon;
  final List<InlineSpan> spans;
  final Color? textColor;
  final Widget? trailing;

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
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}
