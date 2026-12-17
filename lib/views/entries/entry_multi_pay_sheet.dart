/// Sheet "Bayar sekaligus": pilih jumlah periode tenor dan total dibayar.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/entry_actions_controller.dart';
import '../../models/action_result.dart';
import '../../models/api_error.dart';
import '../../models/entry.dart';
import '../../utils/amount_input.dart';
import '../../utils/date_helper.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_select.dart';
import '../widgets/app_segmented.dart';
import '../widgets/money_field.dart';
import '../../utils/app_haptics.dart';

/// Buka sheet bayar sekaligus. Mengembalikan [ActionResult] bila sukses.
Future<ActionResult?> showEntryMultiPaySheet(
  BuildContext context, {
  required Entry entry,
  required EntryActionsController actions,
}) async {
  final formKey = GlobalKey<_MultiPayFormState>();
  final saving = false.obs;
  final errorText = ValueNotifier<String?>(null);
  final result = await showAppBottomSheet<ActionResult>(
    context: context,
    title: 'Bayar sekaligus',
    builder: (_) => _MultiPayForm(
      key: formKey,
      entry: entry,
      actions: actions,
      saving: saving,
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
            () => Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Batal',
                    variant: AppButtonVariant.ghost,
                    onPressed: saving.value
                        ? null
                        : () => Navigator.pop(sheetContext),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Catat pembayaran',
                    icon: Icons.check,
                    loading: saving.value,
                    onPressed: () => formKey.currentState?.submit(),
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
  errorText.dispose();
  return result;
}

class _MultiPayForm extends StatefulWidget {
  const _MultiPayForm({
    super.key,
    required this.entry,
    required this.actions,
    required this.saving,
    required this.errorText,
  });

  final Entry entry;
  final EntryActionsController actions;
  final RxBool saving;
  final ValueNotifier<String?> errorText;

  @override
  State<_MultiPayForm> createState() => _MultiPayFormState();
}

class _MultiPayFormState extends State<_MultiPayForm> {
  late final int _left = _remainingPeriods(widget.entry);
  late int _periods = 1;
  late final TextEditingController _total = TextEditingController(
    text: formatAmountInput(widget.entry.amount, widget.entry.currency),
  );
  bool _totalInvalid = false;

  int _remainingPeriods(Entry entry) {
    final left = (entry.tenorTotal ?? 0) - entry.paidCount;
    return left < 1 ? 1 : left;
  }

  @override
  void dispose() {
    _total.dispose();
    super.dispose();
  }

  void _selectPeriods(int? value) {
    if (value == null) return;
    setState(() {
      _periods = value;
      _total.text = formatAmountInput(
        widget.entry.amount * value,
        widget.entry.currency,
      );
      _totalInvalid = false;
      widget.errorText.value = null;
    });
  }

  Future<void> submit() async {
    if (widget.saving.value) return;
    final total = parseAmountInput(_total.text, widget.entry.currency);
    if (total <= 0) {
      AppHaptics.error();
      setState(() => _totalInvalid = true);
      widget.errorText.value = 'Isi total yang dibayar.';
      return;
    }
    widget.saving.value = true;
    widget.errorText.value = null;
    try {
      final result = await widget.actions.multiPay(
        widget.entry,
        periods: _periods,
        total: total,
      );
      if (!mounted) return;
      widget.saving.value = false;
      Navigator.of(context).pop(result);
    } on ApiException catch (error) {
      if (mounted) widget.errorText.value = error.message;
    } catch (_) {
      if (mounted) widget.errorText.value = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      if (widget.saving.value) widget.saving.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ListView(
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Text(
          '${widget.entry.name}, sisa $_left periode mulai '
          '${formatGroupDate(widget.entry.dueDate)}.',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: 13.5,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Jumlah periode',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: AppSelect<int>(
                value: _periods,
                label: 'Jumlah periode',
                options: [
                  for (var count = 1; count <= _left; count++)
                    AppSegmentedOption(value: count, label: '$count periode'),
                ],
                onChanged: widget.saving.value ? (_) {} : _selectPeriods,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: AppButton(
                label: 'Lunasi semua',
                variant: AppButtonVariant.secondary,
                onPressed: widget.saving.value
                    ? null
                    : () => _selectPeriods(_left),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(
              'Total dibayar',
              style: theme.textTheme.bodySmall?.copyWith(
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
        const SizedBox(height: 6),
        MoneyField(
          controller: _total,
          currency: widget.entry.currency,
          hasError: _totalInvalid,
          fontSize: 15,
          onChanged: (_) {
            setState(() => _totalInvalid = false);
            widget.errorText.value = null;
          },
        ),
        const SizedBox(height: 8),
        Text('Ubah totalnya kalau ada diskon atau penalti.', style: hintStyle),
      ],
    );
  }
}
