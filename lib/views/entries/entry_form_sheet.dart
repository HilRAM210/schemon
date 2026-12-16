/// Sheet form tambah/edit jadwal sesuai prototipe: grid tipe, nominal besar,
/// pencatatan, jenis nominal, jatuh tempo, tenor, dan "Pengaturan lain".
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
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
import '../widgets/app_segmented.dart';
import '../widgets/app_switch.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_toast.dart';
import '../widgets/empty_illustration.dart';
import '../widgets/reminder_chips.dart';
import '../widgets/stepper_input.dart';
import '../widgets/type_icon.dart';

/// Buka sheet form tambah/edit jadwal. Mengembalikan `true` bila tersimpan.
///
/// Sheet ini bisa dibuka menumpuk di atas sheet lain (mis. Detail Jadwal);
/// sheet di bawahnya tidak ikut tertutup.
Future<bool> showEntryFormSheet(
  BuildContext context, {
  required EntriesController controller,
  Entry? entry,
}) async {
  final formKey = GlobalKey<_EntryFormState>();
  final saving = false.obs;
  // Pesan error dan penanda shake dibagikan ke footer lewat notifier karena
  // footer berada di luar subtree form.
  final errorText = ValueNotifier<String?>(null);
  final shakeTick = ValueNotifier<int>(0);
  final saved = await showAppBottomSheet<bool>(
    context: context,
    title: entry == null ? 'Tambah Jadwal' : 'Edit Jadwal',
    subtitle: '* Wajib diisi',
    builder: (_) => _EntryForm(
      key: formKey,
      controller: controller,
      entry: entry,
      saving: saving,
      errorText: errorText,
      shakeTick: shakeTick,
    ),
    footer: Builder(
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ErrorLine(message: errorText, shakeTick: shakeTick),
          Obx(
            () => AppButton(
              label: entry == null ? 'Tambah Jadwal' : 'Simpan Perubahan',
              icon: Icons.check,
              expanded: true,
              loading: saving.value,
              onPressed: () => formKey.currentState?.submit(),
            ),
          ),
        ],
      ),
    ),
  );
  saving.close();
  errorText.dispose();
  shakeTick.dispose();
  final savedOk = saved == true;
  if (savedOk && context.mounted) {
    showAppToast(
      context,
      entry == null ? 'Jadwal ditambahkan' : 'Perubahan disimpan',
    );
  }
  return savedOk;
}

/// Baris error di footer: satu pesan + animasi shake seperti `.shake`.
class _ErrorLine extends StatefulWidget {
  const _ErrorLine({required this.message, required this.shakeTick});

  final ValueNotifier<String?> message;
  final ValueNotifier<int> shakeTick;

  @override
  State<_ErrorLine> createState() => _ErrorLineState();
}

class _ErrorLineState extends State<_ErrorLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  int _lastShake = -1;

  @override
  void initState() {
    super.initState();
    widget.shakeTick.addListener(_onShake);
  }

  void _onShake() {
    if (_lastShake != widget.shakeTick.value) {
      _lastShake = widget.shakeTick.value;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    widget.shakeTick.removeListener(_onShake);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<String?>(
      valueListenable: widget.message,
      builder: (context, message, _) {
        if (message == null) return const SizedBox.shrink();
        _onShake();
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final dx = _controller.value < 0.25
                ? -4 * (_controller.value / 0.25)
                : _controller.value < 0.75
                ? -4 + 8 * ((_controller.value - 0.25) / 0.5)
                : 4 * (1 - (_controller.value - 0.75) / 0.25);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.error,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EntryForm extends StatefulWidget {
  const _EntryForm({
    super.key,
    required this.controller,
    required this.saving,
    required this.errorText,
    required this.shakeTick,
    this.entry,
  });

  final EntriesController controller;
  final Entry? entry;
  final RxBool saving;
  final ValueNotifier<String?> errorText;
  final ValueNotifier<int> shakeTick;

  @override
  State<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<_EntryForm> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  final _nameFocus = FocusNode();
  final _amountFocus = FocusNode();
  final _dateFocus = FocusNode();

  ScheduleType? _type;
  EntryMode _mode = EntryMode.fixed;
  EntryMode? _prevMode;
  Currency _currency = Currency.idr;
  Exec _exec = Exec.manual;
  ScheduleUnit _unit = ScheduleUnit.month;
  bool _repeat = true;
  int _every = 1;
  int _tenorTotal = 12;
  DateTime? _dueDate;
  bool _dateChanged = false;
  List<int> _rem = [3, 1, 0];
  bool _showAllTypes = false;
  bool _showAdvanced = false;
  bool _nameInvalid = false;
  bool _amountInvalid = false;
  bool _dateInvalid = false;

  /// Tampilkan pesan error di footer dan picu animasi shake.
  void _fail(String message) {
    widget.errorText.value = message;
    widget.shakeTick.value = widget.shakeTick.value + 1;
  }

  List<ScheduleType> get _selectableTypes {
    final result = widget.controller.types
        .where((type) => type.active)
        .toList();
    if (_type != null && !result.any((type) => type.id == _type!.id)) {
      result.insert(0, _type!);
    }
    return result;
  }

  /// Box tenor: mengikuti tipe terpilih, kecuali edit yang mempertahankan
  /// status tenor jadwal selama tipenya tidak berubah.
  bool get _tenorActive {
    final entry = widget.entry;
    if (entry != null && entry.typeId == _type?.id) {
      return entry.tenorTotal != null;
    }
    return _type?.tenorOn ?? false;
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
    } else if (widget.controller.types.isNotEmpty) {
      _copyTypeDefaults(
        widget.controller.types.firstWhereOrNull((t) => t.active),
      );
      _dueDate = dateOnly(DateTime.now());
    }
    if (_exec == Exec.auto) _forceFixedMode();
  }

  String _amountForEditing(double amount, Currency currency) =>
      currency == Currency.idr
      ? NumberFormat.decimalPattern('id_ID').format(amount.round())
      : amount.toStringAsFixed(2).replaceAll('.', ',');

  /// Salin bawaan tipe; hanya untuk form baru, edit mempertahankan pilihan.
  void _copyTypeDefaults(ScheduleType? type) {
    if (type == null) return;
    setState(() {
      _type = type;
      _mode = type.mode;
      _prevMode = null;
      _exec = type.mode == EntryMode.fixed ? type.exec : Exec.manual;
      _repeat = type.tenorOn || type.repeat;
      _unit = type.unit;
      _every = type.every.clamp(1, 60);
      _tenorTotal = type.tenor.clamp(2, 60);
      _amount.clear();
      widget.errorText.value = null;
    });
    if (_exec == Exec.auto) _forceFixedMode();
    _clampRem();
  }

  /// Otomatis mengunci jenis nominal ke Tetap; pilihan lama dipulihkan saat
  /// kembali ke Manual.
  void _forceFixedMode() {
    if (_exec == Exec.auto && _mode != EntryMode.fixed) {
      _prevMode = _mode;
      _mode = EntryMode.fixed;
    } else if (_exec != Exec.auto && _prevMode != null) {
      _mode = _prevMode!;
      _prevMode = null;
    }
    _clampRem();
  }

  void _clampRem() {
    _rem = clampRem(
      _exec == Exec.auto && !_rem.contains(0) ? [..._rem, 0] : _rem,
      remMax(_unit, _every, repeat: _repeat || _tenorActive),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _notes.dispose();
    _nameFocus.dispose();
    _amountFocus.dispose();
    _dateFocus.dispose();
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
        _dateChanged = true;
        _dateInvalid = false;
        widget.errorText.value = null;
      });
    }
  }

  Future<void> submit() async {
    if (widget.saving.value) return;
    setState(() {
      _nameInvalid = false;
      _amountInvalid = false;
      _dateInvalid = false;
      widget.errorText.value = null;
    });

    // Validasi berurutan seperti prototipe; pesan pertama yang tampil.
    FocusNode? focus;
    if (validateName(_name.text) != null) {
      setState(() => _nameInvalid = true);
      _fail('Nama wajib diisi.');
      focus = _nameFocus;
    } else if (_mode != EntryMode.open && _parsedAmount() <= 0) {
      setState(() => _amountInvalid = true);
      _fail('Nominal wajib diisi, atau pilih jenis Terbuka.');
      focus = _amountFocus;
    } else if (validateDueDate(_dueDate) != null) {
      setState(() => _dateInvalid = true);
      _fail('Tanggal jatuh tempo wajib diisi.');
      focus = _dateFocus;
    }
    if (focus != null) {
      focus.requestFocus();
      return;
    }
    if (_type == null) {
      _fail('Pilih tipe jadwal terlebih dahulu.');
      return;
    }

    final effectiveExec = _mode == EntryMode.fixed ? _exec : Exec.manual;
    final effectiveRepeat = _tenorActive ? true : _repeat;
    final amount = _mode == EntryMode.open ? 0.0 : _parsedAmount();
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
            tenorTotal: _tenorActive ? _tenorTotal : null,
            rem: _rem,
            notes: _notes.text.trim(),
          ),
        );
      } else {
        // dueDate hanya dikirim bila benar-benar diubah, supaya anchorDay
        // jadwal bulanan tidak ikut bergeser.
        await widget.controller.updateEntry(
          entry.id,
          EntryUpdate(
            typeId: _type!.id,
            name: _name.text.trim(),
            dueDate: _dateChanged ? _dueDate : null,
            mode: _mode,
            currency: _currency,
            amount: amount,
            exec: effectiveExec,
            repeat: effectiveRepeat,
            unit: _unit,
            every: _every,
            tenorTotal: _tenorActive ? _tenorTotal : null,
            clearTenorTotal: !_tenorActive && entry.tenorTotal != null,
            rem: _rem,
            notes: _notes.text.trim(),
          ),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) _fail(error.message);
    } catch (_) {
      if (mounted) _fail('Terjadi kesalahan. Coba lagi.');
    } finally {
      widget.saving.value = false;
    }
  }

  /// Nominal mentah dari input: IDR dibuang pemisah ribuannya, USD memakai
  /// koma sebagai desimal.
  double _parsedAmount() {
    final raw = _amount.text.trim();
    if (raw.isEmpty) return 0;
    return _currency == Currency.idr
        ? (double.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        : (double.tryParse(raw.replaceAll(',', '.')) ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final activeTypes = _selectableTypes;
    final current = _type;
    final tenor = _tenorActive;
    final isEditing = widget.entry != null;

    // Tipe ditampilkan 4 lebih dulu, sisanya di balik tombol perluasan.
    final visibleTypes = _showAllTypes ? activeTypes : activeTypes.take(4);
    final hiddenCount = activeTypes.length - 4;

    return ListView(
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (activeTypes.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const EmptyIllustration(),
                  const SizedBox(height: 8),
                  const Text(
                    'Belum ada tipe aktif',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Aktifkan atau buat tipe dulu di tab Tipe.',
                    style: hintStyle,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Buka Tipe',
                    icon: Icons.widgets_outlined,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          )
        else ...[
          _FieldLabel('Tipe', required: true),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 10) / 2;
              return Column(
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final type in visibleTypes)
                        SizedBox(
                          width: width,
                          child: _TypeChoice(
                            type: type,
                            selected: type.id == current?.id,
                            onTap:
                                isEditing &&
                                    widget.entry!.paidCount > 0 &&
                                    (type.direction !=
                                            widget.entry!.direction ||
                                        type.tenorOn !=
                                            (widget.entry!.tenorTotal != null))
                                ? null
                                : () => isEditing
                                      ? setState(() {
                                          _type = type;
                                          widget.errorText.value = null;
                                        })
                                      : _copyTypeDefaults(type),
                          ),
                        ),
                    ],
                  ),
                  if (hiddenCount > 0 || _showAllTypes)
                    TextButton(
                      onPressed: () =>
                          setState(() => _showAllTypes = !_showAllTypes),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _showAllTypes
                                ? 'Ringkas'
                                : 'Lihat $hiddenCount tipe lainnya',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Icon(
                            _showAllTypes
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          if (current != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${current.direction == Direction.income ? 'Pemasukan' : 'Pengeluaran'}'
                    '${tenor ? ', pakai tenor' : ''}, sesuai tipe',
                    style: hintStyle,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Nama',
            required: true,
            controller: _name,
            focusNode: _nameFocus,
            hintText: current?.hint ?? 'Contoh: Tagihan listrik',
            maxLength: 60,
            hasError: _nameInvalid,
            onChanged: (_) => setState(() {
              _nameInvalid = false;
              widget.errorText.value = null;
            }),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _FieldLabel(
                  _mode == EntryMode.estimate ? 'Perkiraan nominal' : 'Nominal',
                  required: _mode != EntryMode.open,
                ),
              ),
              SizedBox(
                width: 104,
                child: AppSegmented<Currency>(
                  compact: true,
                  options: const [
                    AppSegmentedOption(value: Currency.idr, label: 'Rp'),
                    AppSegmentedOption(value: Currency.usd, label: 'USD'),
                  ],
                  selected: _currency,
                  onChanged: _mode == EntryMode.open
                      ? null
                      : (value) => setState(() {
                          _currency = value;
                          _amountInvalid = false;
                          widget.errorText.value = null;
                        }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_mode != EntryMode.open)
            _MoneyField(
              controller: _amount,
              focusNode: _amountFocus,
              currency: _currency,
              hasError: _amountInvalid,
              onChanged: (_) => setState(() {
                _amountInvalid = false;
                widget.errorText.value = null;
              }),
            ),
          if (_currency == Currency.usd && _mode != EntryMode.open) ...[
            const SizedBox(height: 6),
            Builder(
              builder: (context) {
                final rate =
                    Get.find<AuthController>().user.value?.usdRate ?? 0;
                final parsed = _parsedAmount();
                if (rate <= 0 || parsed <= 0) return const SizedBox.shrink();
                return Text(
                  'Setara ${formatAmount(parsed * rate, 'IDR')} '
                  '(kurs ${formatAmount(rate, 'IDR')} per \$1)',
                  style: hintStyle?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 16),
          _FieldLabel('Pencatatan'),
          const SizedBox(height: 6),
          AppSegmented<Exec>(
            options: const [
              AppSegmentedOption(
                value: Exec.manual,
                label: 'Manual',
                icon: Icons.pan_tool_alt_outlined,
              ),
              AppSegmentedOption(
                value: Exec.auto,
                label: 'Otomatis',
                icon: Icons.bolt,
              ),
            ],
            selected: _mode == EntryMode.fixed ? _exec : Exec.manual,
            onChanged: (value) => setState(() {
              _exec = value;
              _forceFixedMode();
            }),
          ),
          const SizedBox(height: 6),
          Text(
            _exec == Exec.auto
                ? 'Tercatat $_verb otomatis saat jatuh tempo. Bisa dibatalkan.'
                : 'Kamu yang menandai. Jika lewat tanggal, statusnya Terlambat.',
            style: hintStyle,
          ),
          const SizedBox(height: 16),
          _FieldLabel('Jenis nominal'),
          const SizedBox(height: 6),
          AppSegmented<EntryMode>(
            options: [
              const AppSegmentedOption(value: EntryMode.fixed, label: 'Tetap'),
              AppSegmentedOption(
                value: EntryMode.estimate,
                label: 'Estimasi',
                enabled: _exec != Exec.auto,
              ),
              AppSegmentedOption(
                value: EntryMode.open,
                label: 'Terbuka',
                enabled: _exec != Exec.auto,
              ),
            ],
            selected: _mode,
            onChanged: (value) => setState(() {
              _mode = value;
              if (_mode != EntryMode.fixed) {
                _exec = Exec.manual;
                _prevMode = null;
              }
              _amountInvalid = false;
              widget.errorText.value = null;
            }),
          ),
          const SizedBox(height: 6),
          Text(
            _exec == Exec.auto
                ? 'Pencatatan otomatis hanya untuk nominal Tetap.'
                : switch (_mode) {
                    EntryMode.fixed => 'Jumlahnya sama setiap periode.',
                    EntryMode.estimate =>
                      'Isi nominal sebenarnya saat membayar.',
                    EntryMode.open => 'Nominal diisi saat jadwal diselesaikan.',
                  },
            style: hintStyle,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Jatuh tempo',
            required: true,
            readOnly: true,
            hasError: _dateInvalid,
            focusNode: _dateFocus,
            onTap: _chooseDate,
            hintText: _dueDate == null
                ? 'Pilih tanggal'
                : formatLongDate(_dueDate!),
          ),
          if (_dateNote != null) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.bolt, size: 14, color: theme.colorScheme.primary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _dateNote!,
                    style: hintStyle?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (tenor) ...[
            const SizedBox(height: 16),
            _FormGroup(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _GroupLabel('Total periode'),
                          if (widget.entry != null &&
                              widget.entry!.paidCount > 0)
                            Text(
                              'Sudah dibayar ${widget.entry!.paidCount}',
                              style: hintStyle,
                            ),
                        ],
                      ),
                    ),
                    StepperInput(
                      value: _tenorTotal,
                      min: 2,
                      max: 60,
                      onChanged: (value) => setState(() => _tenorTotal = value),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          _FormGroup(
            child: Column(
              children: [
                InkWell(
                  onTap: () => setState(() => _showAdvanced = !_showAdvanced),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.settings_outlined,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _GroupLabel('Pengaturan lain'),
                              Text(
                                _advancedSummary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: hintStyle,
                              ),
                            ],
                          ),
                        ),
                        RotatedBox(
                          quarterTurns: _showAdvanced ? 2 : 0,
                          child: Icon(
                            Icons.keyboard_arrow_down,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showAdvanced) ...[
                  if (!tenor) ...[
                    const _Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          const Expanded(child: _GroupLabel('Berulang')),
                          AppSwitch(
                            value: _repeat,
                            onChanged: (value) => setState(() {
                              _repeat = value;
                              _clampRem();
                            }),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_repeat || tenor)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Text(
                            'Setiap',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 10),
                          StepperInput(
                            value: _every,
                            min: 1,
                            max: 60,
                            onChanged: (value) => setState(() {
                              _every = value;
                              _clampRem();
                            }),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: _unitDropdown()),
                        ],
                      ),
                    ),
                  const _Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _GroupLabel('Pengingat'),
                        const SizedBox(height: 2),
                        Text(
                          'Boleh pilih beberapa. H-0 berarti hari jatuh tempo.',
                          style: hintStyle,
                        ),
                        const SizedBox(height: 8),
                        ReminderChips(
                          selected: _rem,
                          max: remMax(_unit, _every, repeat: _repeat || tenor),
                          onChanged: (value) => setState(() {
                            _rem = value;
                            _clampRem();
                          }),
                        ),
                        if (remMax(_unit, _every, repeat: _repeat || tenor) <
                            7) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Untuk jadwal ${everyLabel(_unit, _every).toLowerCase()}, '
                            'pengingat ${remMax(_unit, _every, repeat: _repeat || tenor) == 0 ? 'hanya di hari jatuh tempo' : 'paling awal H-${remMax(_unit, _every, repeat: _repeat || tenor)}'}.',
                            style: hintStyle?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const _Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: AppTextField(
                      label: 'Catatan',
                      controller: _notes,
                      maxLength: 200,
                      maxLines: 2,
                      hintText: 'Contoh: nomor rekening atau detail paket',
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _unitDropdown() {
    return DropdownButtonFormField<ScheduleUnit>(
      initialValue: _unit,
      isExpanded: true,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(fontSize: 13.5, fontWeight: FontWeight.w600),
      decoration: const InputDecoration(
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      items: const [
        DropdownMenuItem(value: ScheduleUnit.day, child: Text('hari')),
        DropdownMenuItem(value: ScheduleUnit.week, child: Text('minggu')),
        DropdownMenuItem(value: ScheduleUnit.month, child: Text('bulan')),
        DropdownMenuItem(value: ScheduleUnit.year, child: Text('tahun')),
      ],
      onChanged: (value) => setState(() {
        if (value != null) {
          _unit = value;
          _clampRem();
        }
      }),
    );
  }

  String get _verb {
    final isIn = _type?.direction == Direction.income;
    return isIn ? 'diterima' : 'dibayar';
  }

  /// Catatan di bawah jatuh tempo, hanya untuk pencatatan otomatis.
  String? get _dateNote {
    if (_exec != Exec.auto || _dueDate == null) return null;
    if (widget.entry?.completed == true) return null;
    final today = dateOnly(DateTime.now());
    final date = dateOnly(_dueDate!);
    if (isSameDay(date, today)) {
      return 'Akan langsung tercatat $_verb setelah disimpan.';
    }
    if (date.isBefore(today)) {
      return 'Tanggal yang sudah lewat perlu kamu tandai sendiri.';
    }
    return null;
  }

  String get _advancedSummary {
    final parts = <String>[
      _repeat || _tenorActive ? everyLabel(_unit, _every) : 'Sekali',
      remLabel(_rem),
      if (_notes.text.trim().isNotEmpty) 'Ada catatan',
    ];
    return parts.join(', ');
  }
}

/// Format angka dengan pemisah ribuan saat diketik, maksimal 12 digit.
class _ThousandsFormatter extends TextInputFormatter {
  final NumberFormat _format = NumberFormat.decimalPattern('id_ID');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return newValue.copyWith(text: '');
    }
    final capped = digits.length > 12 ? digits.substring(0, 12) : digits;
    final formatted = _format.format(int.parse(capped));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Input nominal besar ala prototipe: simbol kiri, angka 24px tebal.
class _MoneyField extends StatefulWidget {
  const _MoneyField({
    required this.controller,
    required this.focusNode,
    required this.currency,
    required this.hasError,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final Currency currency;
  final bool hasError;
  final ValueChanged<String> onChanged;

  @override
  State<_MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<_MoneyField> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_focused != widget.focusNode.hasFocus) {
      setState(() => _focused = widget.focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.hasError
              ? palette.danger.withValues(alpha: 0.7)
              : _focused
              ? palette.primary.withValues(alpha: 0.6)
              : palette.line,
        ),
        color: palette.base,
        boxShadow: widget.hasError
            ? [
                BoxShadow(
                  color: palette.danger.withValues(alpha: 0.12),
                  spreadRadius: 3,
                ),
              ]
            : _focused
            ? [
                BoxShadow(
                  color: palette.primary.withValues(alpha: 0.15),
                  spreadRadius: 3,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              widget.currency == Currency.idr ? 'Rp' : r'$',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: palette.sub,
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              onChanged: widget.onChanged,
              keyboardType: widget.currency == Currency.idr
                  ? TextInputType.number
                  : const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                widget.currency == Currency.idr
                    ? _ThousandsFormatter()
                    : TextInputFormatter.withFunction((oldValue, newValue) {
                        final valid = RegExp(r'^\d{0,9}(?:[.,]\d{0,2})?$')
                            .hasMatch(newValue.text);
                        return valid ? newValue : oldValue;
                      }),
              ],
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: palette.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: palette.sub.withValues(alpha: 0.4),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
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
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? palette.primary
                : onTap == null
                ? palette.line.withValues(alpha: 0.5)
                : palette.line,
          ),
          color: selected ? palette.primarySoft : palette.surface,
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: palette.primary.withValues(alpha: 0.5),
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            TypeIcon.fromType(type, size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                type.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? palette.primary
                      : onTap == null
                      ? palette.sub
                      : palette.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormGroup extends StatelessWidget {
  const _FormGroup({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: child,
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.7),
  );
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontSize: 13.5, fontWeight: FontWeight.w600),
  );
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
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      if (required)
        Text(
          ' *',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.error,
          ),
        ),
    ],
  );
}
