import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/entries_controller.dart';
import '../../models/api_error.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../models/inputs.dart';
import '../../models/schedule_type.dart';
import '../../utils/date_helper.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_toast.dart';
import '../widgets/reminder_chips.dart';
import '../widgets/stepper_input.dart';
import '../widgets/type_icon.dart';

Future<void> showEntryFormSheet(
  BuildContext context, {
  required EntriesController controller,
  Entry? entry,
}) async {
  final formKey = GlobalKey<_EntryFormState>();
  final saving = false.obs;
  final saved = await showAppBottomSheet<bool>(
    context: context,
    title: entry == null ? 'Tambah Jadwal' : 'Ubah Jadwal',
    subtitle: 'Atur nominal dan pengulangan sesuai kebutuhan.',
    builder: (_) => _EntryForm(
      key: formKey,
      controller: controller,
      entry: entry,
      saving: saving,
    ),
    footer: Builder(
      builder: (sheetContext) => Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Batal',
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.pop(sheetContext),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Obx(
              () => AppButton(
                label: entry == null ? 'Tambah Jadwal' : 'Simpan perubahan',
                loading: saving.value,
                onPressed: () => formKey.currentState?.submit(),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  saving.close();
  if (saved == true && context.mounted) {
    showAppToast(
      context,
      entry == null ? 'Jadwal ditambahkan.' : 'Perubahan jadwal disimpan.',
    );
  }
}

class _EntryForm extends StatefulWidget {
  const _EntryForm({
    super.key,
    required this.controller,
    required this.saving,
    this.entry,
  });

  final EntriesController controller;
  final Entry? entry;
  final RxBool saving;

  @override
  State<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<_EntryForm> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _notes = TextEditingController();

  ScheduleType? _type;
  EntryMode _mode = EntryMode.fixed;
  Currency _currency = Currency.idr;
  Exec _exec = Exec.manual;
  ScheduleUnit _unit = ScheduleUnit.month;
  bool _repeat = true;
  int _every = 1;
  int _tenorTotal = 12;
  DateTime? _dueDate;
  List<int> _rem = [3, 1, 0];
  String? _nameError;
  String? _amountError;
  String? _dateError;
  String? _serverError;
  int _shakeKey = 0;

  List<ScheduleType> get _selectableTypes {
    final result = widget.controller.types
        .where((type) => type.active)
        .toList();
    if (_type != null && !result.any((type) => type.id == _type!.id)) {
      result.insert(0, _type!);
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    if (entry != null) {
      _name.text = entry.name;
      _amount.text = entry.mode == EntryMode.open
          ? ''
          : _amountForEditing(entry.amount, entry.currency);
      _notes.text = entry.notes ?? '';
      _type = widget.controller.types.firstWhereOrNull(
        (type) => type.id == entry.typeId,
      );
      _mode = entry.mode;
      _currency = entry.currency;
      _exec = entry.exec;
      _repeat = entry.repeat;
      _unit = entry.unit;
      _every = entry.every.clamp(1, 60);
      _tenorTotal = (entry.tenorTotal ?? _type?.tenor ?? 12).clamp(2, 60);
      _dueDate = entry.dueDate;
      _rem = List<int>.from(entry.rem);
      if (_exec == Exec.auto) {
        _rem = clampRem([..._rem, 0], remMax(_unit, _every));
      }
    } else if (widget.controller.types.isNotEmpty) {
      _copyTypeDefaults(
        widget.controller.types.firstWhereOrNull((t) => t.active),
      );
    }
  }

  String _amountForEditing(double amount, Currency currency) =>
      currency == Currency.idr
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2);

  void _copyTypeDefaults(ScheduleType? type) {
    if (type == null) return;
    setState(() {
      _type = type;
      _mode = type.mode;
      _exec = type.mode == EntryMode.fixed ? type.exec : Exec.manual;
      _repeat = type.tenorOn || type.repeat;
      _unit = type.unit;
      _every = type.every.clamp(1, 60);
      _tenorTotal = type.tenor.clamp(2, 60);
      _rem = clampRem(
        type.exec == Exec.auto ? [...type.rem, 0] : type.rem,
        remMax(_unit, _every),
      );
      _amount.clear();
      _serverError = null;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? dateOnly(now),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 20),
      helpText: 'Pilih tanggal jatuh tempo',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (selected != null) {
      setState(() {
        _dueDate = selected;
        _dateError = null;
      });
    }
  }

  Future<void> submit() async {
    if (widget.saving.value) return;
    final nameError = validateName(_name.text);
    final amountError = validateAmount(
      _amount.text,
      openMode: _mode == EntryMode.open,
    );
    final dateError = validateDueDate(_dueDate);
    final parsedAmount = _mode == EntryMode.open
        ? 0.0
        : double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    var normalizedAmountError = amountError;
    if (_mode != EntryMode.open && amountError == null) {
      if (parsedAmount == null || parsedAmount <= 0) {
        normalizedAmountError = 'Nominal harus lebih dari 0.';
      } else if (_currency == Currency.idr && parsedAmount % 1 != 0) {
        normalizedAmountError = 'Nominal Rupiah harus berupa bilangan bulat.';
      } else if (_currency == Currency.idr && _amount.text.trim().length > 12) {
        normalizedAmountError = 'Nominal maksimal 12 digit.';
      } else if (_currency == Currency.usd &&
          RegExp(r'^\d+(?:[.,]\d{0,2})?$').hasMatch(_amount.text.trim()) ==
              false) {
        normalizedAmountError = 'Nominal USD maksimal 2 angka desimal.';
      }
    }
    setState(() {
      _nameError = nameError;
      _amountError = normalizedAmountError;
      _dateError = dateError;
      _shakeKey++;
      _serverError = null;
    });
    if (_type == null) {
      setState(() => _serverError = 'Pilih tipe jadwal terlebih dahulu.');
      return;
    }
    if (nameError != null ||
        normalizedAmountError != null ||
        dateError != null) {
      return;
    }

    final effectiveExec = _mode == EntryMode.fixed ? _exec : Exec.manual;
    final effectiveRepeat = _type!.tenorOn ? true : _repeat;
    final effectiveRem = clampRem(
      effectiveExec == Exec.auto && !_rem.contains(0) ? [..._rem, 0] : _rem,
      remMax(_unit, _every),
    );
    final amount = parsedAmount ?? 0;
    widget.saving.value = true;
    try {
      final entry = widget.entry;
      if (entry == null) {
        await widget.controller.createEntry(
          EntryInput(
            typeId: _type!.id,
            name: _name.text.trim(),
            dueDate: _dueDate!,
            mode: _mode,
            currency: _currency,
            amount: amount,
            exec: effectiveExec,
            repeat: effectiveRepeat,
            unit: _unit,
            every: _every,
            tenorTotal: _type!.tenorOn ? _tenorTotal : null,
            rem: effectiveRem,
            notes: _notes.text.trim(),
          ),
        );
      } else {
        await widget.controller.updateEntry(
          entry.id,
          EntryUpdate(
            typeId: _type!.id,
            name: _name.text.trim(),
            dueDate: _dueDate!,
            mode: _mode,
            currency: _currency,
            amount: amount,
            exec: effectiveExec,
            repeat: effectiveRepeat,
            unit: _unit,
            every: _every,
            tenorTotal: _type!.tenorOn ? _tenorTotal : null,
            rem: effectiveRem,
            notes: _notes.text.trim(),
          ),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _serverError = error.message);
    } finally {
      widget.saving.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeTypes = _selectableTypes;
    final current = _type;
    final tenor = current?.tenorOn ?? false;
    final amountPrefix = _currency == Currency.idr ? 'Rp ' : r'$ ';
    final isEditing = widget.entry != null;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (activeTypes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('Belum ada tipe aktif. Buat tipe terlebih dahulu.'),
          )
        else ...[
          _FieldLabel('Tipe', required: true),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final type in activeTypes)
                    SizedBox(
                      width: width,
                      child: _TypeChoice(
                        type: type,
                        selected: type.id == current?.id,
                        onTap:
                            isEditing &&
                                widget.entry!.paidCount > 0 &&
                                (type.direction != widget.entry!.direction ||
                                    type.tenorOn !=
                                        (widget.entry!.tenorTotal != null))
                            ? null
                            : () => _copyTypeDefaults(type),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          AppTextField(
            label: 'Nama jadwal',
            required: true,
            controller: _name,
            hintText: current?.hint ?? 'Contoh: Listrik rumah',
            maxLength: 60,
            errorText: _nameError,
            shakeKey: _shakeKey,
            onChanged: (_) => setState(() => _nameError = null),
          ),
          const SizedBox(height: 16),
          _FieldLabel('Nominal', required: _mode != EntryMode.open),
          const SizedBox(height: 8),
          SegmentedButton<EntryMode>(
            segments: const [
              ButtonSegment(value: EntryMode.fixed, label: Text('Tetap')),
              ButtonSegment(value: EntryMode.estimate, label: Text('Estimasi')),
              ButtonSegment(value: EntryMode.open, label: Text('Terbuka')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) => setState(() {
              _mode = selection.first;
              if (_mode != EntryMode.fixed) _exec = Exec.manual;
              _amountError = null;
            }),
          ),
          if (_mode != EntryMode.open) ...[
            const SizedBox(height: 12),
            SegmentedButton<Currency>(
              segments: const [
                ButtonSegment(value: Currency.idr, label: Text('IDR')),
                ButtonSegment(value: Currency.usd, label: Text('USD')),
              ],
              selected: {_currency},
              onSelectionChanged: (selection) => setState(() {
                _currency = selection.first;
                _amountError = null;
              }),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Nominal per periode',
              required: true,
              controller: _amount,
              prefixText: amountPrefix,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                _currency == Currency.idr
                    ? FilteringTextInputFormatter.digitsOnly
                    : TextInputFormatter.withFunction((oldValue, newValue) {
                        final valid = RegExp(r'^\d{0,12}(?:[.,]\d{0,2})?$')
                            .hasMatch(newValue.text);
                        return valid ? newValue : oldValue;
                      }),
              ],
              maxLength: _currency == Currency.idr ? 12 : 15,
              hintText: _currency == Currency.idr ? '0' : '0,00',
              errorText: _amountError,
              shakeKey: _shakeKey,
              onChanged: (_) => setState(() => _amountError = null),
            ),
            if (_currency == Currency.usd)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Kurs akun: 1 USD ≈ ${formatAmount(Get.find<AuthController>().user.value?.usdRate ?? 0, 'IDR')}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Nominal dicatat saat jadwal diselesaikan.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 16),
          _FieldLabel('Pencatatan'),
          const SizedBox(height: 8),
          SegmentedButton<Exec>(
            segments: const [
              ButtonSegment(value: Exec.manual, label: Text('Manual')),
              ButtonSegment(value: Exec.auto, label: Text('Otomatis')),
            ],
            selected: {_mode == EntryMode.fixed ? _exec : Exec.manual},
            onSelectionChanged: _mode != EntryMode.fixed
                ? null
                : (selection) => setState(() {
                    _exec = selection.first;
                    if (_exec == Exec.auto) {
                      _rem = clampRem([..._rem, 0], remMax(_unit, _every));
                    }
                  }),
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Jatuh tempo',
            required: true,
            readOnly: true,
            onTap: _chooseDate,
            hintText: _dueDate == null
                ? 'Pilih tanggal'
                : formatLongDate(_dueDate!),
            errorText: _dateError,
            shakeKey: _shakeKey,
          ),
          if (tenor) ...[
            const SizedBox(height: 16),
            StepperInput(
              label: 'Total periode tenor',
              value: _tenorTotal,
              min: 2,
              max: 60,
              onChanged: (value) => setState(() => _tenorTotal = value),
            ),
          ] else ...[
            const SizedBox(height: 16),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Jadwal berulang'),
              value: _repeat,
              onChanged: (value) => setState(() => _repeat = value),
            ),
          ],
          if (_repeat || tenor) ...[
            const SizedBox(height: 4),
            DropdownButtonFormField<ScheduleUnit>(
              initialValue: _unit,
              decoration: const InputDecoration(labelText: 'Berulang setiap'),
              items: const [
                DropdownMenuItem(value: ScheduleUnit.day, child: Text('Hari')),
                DropdownMenuItem(
                  value: ScheduleUnit.week,
                  child: Text('Minggu'),
                ),
                DropdownMenuItem(
                  value: ScheduleUnit.month,
                  child: Text('Bulan'),
                ),
                DropdownMenuItem(
                  value: ScheduleUnit.year,
                  child: Text('Tahun'),
                ),
              ],
              onChanged: (value) => setState(() {
                if (value != null) {
                  _unit = value;
                  _rem = clampRem(_rem, remMax(_unit, _every));
                }
              }),
            ),
            const SizedBox(height: 10),
            StepperInput(
              label: 'Interval',
              value: _every,
              min: 1,
              max: 60,
              onChanged: (value) => setState(() {
                _every = value;
                _rem = clampRem(_rem, remMax(_unit, _every));
              }),
            ),
          ],
          const SizedBox(height: 18),
          _FieldLabel('Pengingat'),
          const SizedBox(height: 8),
          ReminderChips(
            selected: _rem,
            max: remMax(_unit, _every),
            onChanged: (value) => setState(
              () => _rem = _exec == Exec.auto
                  ? clampRem([...value, 0], remMax(_unit, _every))
                  : value,
            ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Catatan',
            controller: _notes,
            maxLength: 200,
            maxLines: 3,
            hintText: 'Catatan tambahan (opsional)',
          ),
          if (_serverError != null) ...[
            const SizedBox(height: 12),
            Text(
              _serverError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

class _TypeChoice extends StatelessWidget {
  const _TypeChoice({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final ScheduleType type;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
          color: selected
              ? theme.colorScheme.primary.withValues(alpha: 0.07)
              : null,
        ),
        child: Row(
          children: [
            TypeIcon.fromType(type, size: 34),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                type.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label, {this.required = false});

  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      if (required)
        Text(
          ' *',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
    ],
  );
}
