/// Sheet "Detail Riwayat": edit nominal/tanggal catatan, batalkan catatan
/// terbaru, atau hapus catatan lama.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/entry_actions_controller.dart';
import '../../models/api_error.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../models/history_item.dart';
import '../../utils/amount_input.dart';
import '../../utils/date_helper.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_date_field.dart';
import '../widgets/confirm_sheet.dart';
import '../widgets/money_field.dart';
import '../widgets/type_icon.dart';
import '../../utils/app_haptics.dart';

/// Pesan sukses dari API setelah catatan disimpan atau dihapus.
class HistoryDetailOutcome {
  const HistoryDetailOutcome(this.message, this.entry);

  final String message;

  /// Entri hasil perubahan, dipakai untuk menyegarkan sheet detail.
  final Entry? entry;
}

Future<HistoryDetailOutcome?> showEntryHistorySheet(
  BuildContext context, {
  required Entry entry,
  required HistoryItem item,
  required EntryActionsController actions,
}) async {
  final formKey = GlobalKey<_HistoryFormState>();
  final saving = false.obs;
  final deleting = false.obs;
  final errorText = ValueNotifier<String?>(null);
  final latest = item.last;
  final result = await showAppBottomSheet<HistoryDetailOutcome>(
    context: context,
    title: 'Detail Riwayat',
    subtitle: '* Wajib diisi',
    builder: (_) => _HistoryForm(
      key: formKey,
      entry: entry,
      item: item,
      actions: actions,
      saving: saving,
      deleting: deleting,
      errorText: errorText,
    ),
    footer: Builder(
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<String?>(
            valueListenable: errorText,
            builder: (context, message, _) {
              if (message == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              );
            },
          ),
          Obx(
            () => AppButton(
              label: 'Simpan Catatan',
              icon: Icons.check,
              expanded: true,
              loading: saving.value,
              onPressed: saving.value || deleting.value
                  ? null
                  : () => formKey.currentState?.save(),
            ),
          ),
          const SizedBox(height: 10),
          Obx(
            () => Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Lihat Jadwal',
                    icon: Icons.calendar_today_outlined,
                    variant: AppButtonVariant.secondary,
                    onPressed: saving.value || deleting.value
                        ? null
                        : () => Navigator.pop(sheetContext),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: latest ? 'Batalkan' : 'Hapus',
                    icon: latest ? Icons.undo_outlined : Icons.delete_outline,
                    variant: AppButtonVariant.danger,
                    loading: deleting.value,
                    onPressed: saving.value || deleting.value
                        ? null
                        : () => formKey.currentState?.remove(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  saving.close();
  deleting.close();
  errorText.dispose();
  return result;
}

class _HistoryForm extends StatefulWidget {
  const _HistoryForm({
    super.key,
    required this.entry,
    required this.item,
    required this.actions,
    required this.saving,
    required this.deleting,
    required this.errorText,
  });

  final Entry entry;
  final HistoryItem item;
  final EntryActionsController actions;
  final RxBool saving;
  final RxBool deleting;
  final ValueNotifier<String?> errorText;

  @override
  State<_HistoryForm> createState() => _HistoryFormState();
}

class _HistoryFormState extends State<_HistoryForm> {
  late final TextEditingController _amount = TextEditingController(
    text: formatAmountInput(widget.item.amount, widget.item.currency),
  );
  late DateTime _date = widget.item.date;
  bool _amountInvalid = false;

  String get _word =>
      widget.entry.direction == Direction.income ? 'penerimaan' : 'pembayaran';

  bool get _manualAgain =>
      widget.item.last && (widget.item.auto || widget.entry.canAutoRun);

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final lastDate = DateTime(now.year + 5, 12, 31);
    final initial = _date.isAfter(lastDate) ? lastDate : _date;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: lastDate,
      helpText: 'Pilih tanggal dicatat',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (selected != null && mounted) {
      setState(() => _date = dateOnly(selected));
      widget.errorText.value = null;
    }
  }

  Future<void> save() async {
    if (widget.saving.value || widget.deleting.value) return;
    final amount = parseAmountInput(_amount.text, widget.item.currency);
    if (amount <= 0) {
      AppHaptics.error();
      setState(() => _amountInvalid = true);
      widget.errorText.value = 'Nominal wajib diisi.';
      return;
    }
    widget.saving.value = true;
    widget.errorText.value = null;
    try {
      final result = await widget.actions.updateHistory(
        widget.item,
        amount: amount,
        date: _date,
      );
      if (!mounted) return;
      widget.saving.value = false;
      Navigator.of(context)
          .pop(HistoryDetailOutcome(result.message, result.entry));
    } on ApiException catch (error) {
      if (mounted) widget.errorText.value = error.message;
    } catch (_) {
      if (mounted) widget.errorText.value = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      if (widget.saving.value) widget.saving.value = false;
    }
  }

  Future<void> remove() async {
    if (widget.saving.value || widget.deleting.value) return;
    final latest = widget.item.last;
    final period = formatShortDate(widget.item.forPeriod ?? widget.item.date);
    final confirmed = await showConfirmSheet(
      context,
      title: latest ? 'Batalkan $_word ini?' : 'Hapus catatan ini?',
      message: latest
          ? '“${widget.entry.name}” kembali ke periode $period'
                '${_manualAgain ? ' dan perlu kamu tandai sendiri' : ''}.'
          : 'Hanya catatan ini yang dihapus. Jadwal yang berjalan tidak '
                'berubah.',
      okLabel: latest ? 'Batalkan' : 'Hapus',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    widget.deleting.value = true;
    widget.errorText.value = null;
    try {
      final result = await widget.actions.deleteHistory(widget.item);
      AppHaptics.warning();
      if (!mounted) return;
      widget.deleting.value = false;
      Navigator.of(context)
          .pop(HistoryDetailOutcome(result.message, result.entry));
    } on ApiException catch (error) {
      if (mounted) widget.errorText.value = error.message;
    } catch (_) {
      if (mounted) widget.errorText.value = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      if (widget.deleting.value) widget.deleting.value = false;
    }
  }

  String get _infoText {
    final entry = widget.entry;
    final period = formatShortDate(widget.item.forPeriod ?? widget.item.date);
    final next = entry.completed
        ? ''
        : ' (berikutnya ${formatShortDate(entry.dueDate)})';
    final tail = widget.item.last
        ? 'Ini $_word terbaru, jadi bisa dibatalkan dan jadwal kembali ke '
              'periode $period.'
        : 'Catatan lama hanya bisa dihapus, jadwal tidak ikut mundur.';
    return 'Perubahan di sini tidak memengaruhi jadwal yang berjalan$next. '
        '$tail';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;
    final name = item.entryName.isNotEmpty ? item.entryName : widget.entry.name;
    final period = formatShortDate(item.forPeriod ?? item.date);
    return ListView(
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Row(
          children: [
            TypeIcon.fromSummary(widget.entry.type, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Periode $period${item.auto ? ', otomatis' : ''}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _FieldLabel('Nominal $_word', required: true),
        const SizedBox(height: 6),
        MoneyField(
          controller: _amount,
          currency: item.currency,
          hasError: _amountInvalid,
          fontSize: 20,
          onChanged: (_) {
            setState(() => _amountInvalid = false);
            widget.errorText.value = null;
          },
        ),
        const SizedBox(height: 16),
        AppDateField(
          label: 'Tanggal dicatat',
          value: _date,
          onTap: _chooseDate,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                Icons.info_outline,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _infoText,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  height: 1.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label, {this.required = false});

  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (required)
          Text(
            ' *',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }
}
