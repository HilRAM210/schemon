import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/entries_controller.dart';
import '../../controllers/types_controller.dart';
import '../../models/api_error.dart';
import '../../models/enums.dart';
import '../../models/inputs.dart';
import '../../models/schedule_type.dart';
import '../../utils/app_icons.dart';
import '../../utils/date_helper.dart';
import '../../utils/validators.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_toast.dart';
import '../widgets/reminder_chips.dart';
import '../widgets/stepper_input.dart';
import '../widgets/state_view.dart';
import '../widgets/type_icon.dart';

class TypesPage extends StatelessWidget {
  const TypesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TypesController>();
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Tipe jadwal',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Tambah tipe',
                  onPressed: () => _showTypeForm(context, controller),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.types.isEmpty) {
                return StateView.loading();
              }
              if (controller.errorMessage.value != null &&
                  controller.types.isEmpty) {
                return StateView.error(
                  controller.errorMessage.value!,
                  onRetry: controller.load,
                );
              }
              if (controller.types.isEmpty) {
                return StateView.empty(
                  'Belum ada tipe jadwal. Buat tipe untuk mengatur pengingat dan pengulangan bawaan.',
                  icon: Icons.widgets_outlined,
                );
              }
              return RefreshIndicator(
                onRefresh: controller.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    if (controller.errorMessage.value != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          controller.errorMessage.value!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    for (final type in controller.types)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _TypeCard(
                          type: type,
                          onEdit: () =>
                              _showTypeForm(context, controller, type: type),
                          onToggle: (active) =>
                              _toggleType(context, controller, type, active),
                          onDelete: type.usageCount == 0
                              ? () => _deleteType(context, controller, type)
                              : null,
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Future<void> _showTypeForm(
    BuildContext context,
    TypesController controller, {
    ScheduleType? type,
  }) async {
    final formKey = GlobalKey<_TypeFormState>();
    final saving = false.obs;
    final saved = await showAppBottomSheet<bool>(
      context: context,
      title: type == null ? 'Tipe baru' : 'Ubah tipe',
      subtitle: type == null
          ? 'Atur nilai bawaan untuk jadwal.'
          : 'Pengaturan bawaan untuk jadwal yang memakai tipe ini.',
      builder: (_) => _TypeForm(
        key: formKey,
        controller: controller,
        type: type,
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
                  label: type == null ? 'Buat tipe' : 'Simpan perubahan',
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
    await _syncEntryTypes();
    if (saved == true && context.mounted) {
      showAppToast(context, type == null ? 'Tipe dibuat.' : 'Tipe diperbarui.');
    }
  }

  Future<void> _syncEntryTypes() async {
    try {
      await Get.find<EntriesController>().refreshTypes();
    } on ApiException {
      // Daftar tipe akan disegarkan lagi saat jadwal dimuat berikutnya.
    }
  }

  Future<void> _toggleType(
    BuildContext context,
    TypesController controller,
    ScheduleType type,
    bool active,
  ) async {
    try {
      await controller.setActive(type, active);
      await _syncEntryTypes();
      if (context.mounted) {
        showAppToast(
          context,
          active ? 'Tipe diaktifkan.' : 'Tipe dinonaktifkan.',
        );
      }
    } on ApiException catch (error) {
      if (context.mounted) showAppToast(context, error.message, long: true);
    }
  }

  Future<void> _deleteType(
    BuildContext context,
    TypesController controller,
    ScheduleType type,
  ) async {
    final confirmed = await showAppBottomSheet<bool>(
      context: context,
      title: 'Hapus tipe?',
      subtitle: 'Tipe “${type.name}” tidak dapat dipulihkan.',
      builder: (_) => const Text(
        'Tipe yang masih dipakai oleh jadwal tidak dapat dihapus. Nonaktifkan tipe tersebut sebagai gantinya.',
      ),
      footer: Builder(
        builder: (sheetContext) => Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Batal',
                variant: AppButtonVariant.ghost,
                onPressed: () => Navigator.pop(sheetContext, false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'Hapus tipe',
                variant: AppButtonVariant.dangerSolid,
                onPressed: () => Navigator.pop(sheetContext, true),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await controller.deleteType(type.id);
      await _syncEntryTypes();
      if (context.mounted) showAppToast(context, 'Tipe dihapus.');
    } on ApiException catch (error) {
      if (context.mounted) showAppToast(context, error.message, long: true);
    }
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.type,
    required this.onEdit,
    required this.onToggle,
    this.onDelete,
  });

  final ScheduleType type;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary =
        '${type.direction == Direction.income ? 'Pemasukan' : 'Pengeluaran'} / ${_modeLabel(type.mode)}${type.tenorOn ? ' / Tenor ${type.tenor} periode' : ''}';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
        child: Row(
          children: [
            TypeIcon.fromType(type, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: onEdit,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${type.usageCount} jadwal',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: onEdit,
              tooltip: 'Ubah tipe',
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            if (onDelete != null)
              IconButton(
                onPressed: onDelete,
                tooltip: 'Hapus tipe',
                icon: const Icon(Icons.delete_outline, size: 20),
              ),
            Switch.adaptive(value: type.active, onChanged: onToggle),
          ],
        ),
      ),
    );
  }
}

String _modeLabel(EntryMode mode) => switch (mode) {
  EntryMode.fixed => 'Tetap',
  EntryMode.estimate => 'Estimasi',
  EntryMode.open => 'Terbuka',
};

class _TypeForm extends StatefulWidget {
  const _TypeForm({
    super.key,
    required this.controller,
    required this.saving,
    this.type,
  });

  final TypesController controller;
  final ScheduleType? type;
  final RxBool saving;

  @override
  State<_TypeForm> createState() => _TypeFormState();
}

class _TypeFormState extends State<_TypeForm> {
  final _name = TextEditingController();
  final _hint = TextEditingController();
  Direction _direction = Direction.expense;
  EntryMode _mode = EntryMode.fixed;
  Exec _exec = Exec.manual;
  TypeColor _color = TypeColor.teal;
  String _icon = 'wallet';
  bool _repeat = true;
  bool _tenorOn = false;
  int _tenor = 12;
  int _every = 1;
  ScheduleUnit _unit = ScheduleUnit.month;
  List<int> _rem = [3, 1, 0];
  String? _nameError;
  String? _serverError;

  bool get _locked => (widget.type?.usageCount ?? 0) > 0;

  @override
  void initState() {
    super.initState();
    final type = widget.type;
    if (type == null) return;
    _name.text = type.name;
    _hint.text = type.hint ?? '';
    _direction = type.direction;
    _mode = type.mode;
    _exec = type.exec;
    _color = type.color;
    _icon = type.icon;
    _repeat = type.repeat;
    _tenorOn = type.tenorOn;
    _tenor = type.tenor.clamp(2, 60);
    _every = type.every.clamp(1, 60);
    _unit = type.unit;
    _rem = type.exec == Exec.auto
        ? clampRem([...type.rem, 0], remMax(_unit, _every))
        : List<int>.from(type.rem);
  }

  @override
  void dispose() {
    _name.dispose();
    _hint.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.saving.value) return;
    final name = _name.text.trim();
    setState(() {
      _nameError = validateTypeName(name);
      _serverError = null;
    });
    if (_nameError != null) return;
    final rem = clampRem(_rem, remMax(_unit, _every));
    widget.saving.value = true;
    try {
      final type = widget.type;
      if (type == null) {
        await widget.controller.createType(
          TypeInput(
            name: name,
            icon: _icon,
            color: _color,
            direction: _direction,
            mode: _mode,
            exec: _mode == EntryMode.fixed ? _exec : Exec.manual,
            repeat: _tenorOn || _repeat,
            unit: _unit,
            every: _every,
            tenorOn: _tenorOn,
            tenor: _tenor,
            rem: rem,
            hint: _hint.text.trim(),
          ),
        );
      } else {
        await widget.controller.updateType(
          type.id,
          TypeUpdate(
            name: name,
            icon: _icon,
            color: _color,
            direction: _locked ? null : _direction,
            mode: _mode,
            exec: _mode == EntryMode.fixed ? _exec : Exec.manual,
            repeat: _tenorOn || _repeat,
            unit: _unit,
            every: _every,
            tenorOn: _locked ? null : _tenorOn,
            tenor: _tenor,
            rem: rem,
            hint: _hint.text.trim(),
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
    final type = widget.type;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        TextField(
          controller: _name,
          maxLength: 40,
          onChanged: (_) => setState(() => _nameError = null),
          decoration: InputDecoration(
            labelText: 'Nama tipe *',
            hintText: 'Contoh: Internet rumah',
            errorText: _nameError,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Ikon',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: [
            for (final icon in typeIcons.entries)
              IconButton.filledTonal(
                tooltip: icon.key,
                onPressed: () => setState(() => _icon = icon.key),
                style: IconButton.styleFrom(
                  backgroundColor: _icon == icon.key
                      ? Theme.of(context).colorScheme.primary
                            .withValues(alpha: 0.18)
                      : null,
                  foregroundColor: _icon == icon.key
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                icon: Icon(icon.value, size: 20),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Warna',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: [
            for (final color in TypeColor.values)
              InkWell(
                onTap: () => setState(() => _color = color),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 34,
                  height: 34,
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: AppColors.typeColor(color),
                    shape: BoxShape.circle,
                    border: _color == color
                        ? Border.all(
                            color: Theme.of(context).colorScheme.onSurface,
                            width: 3,
                          )
                        : null,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _ChoiceLabel('Arah dana'),
        const SizedBox(height: 8),
        SegmentedButton<Direction>(
          segments: const [
            ButtonSegment(value: Direction.expense, label: Text('Pengeluaran')),
            ButtonSegment(value: Direction.income, label: Text('Pemasukan')),
          ],
          selected: {_direction},
          onSelectionChanged: _locked
              ? null
              : (selection) => setState(() => _direction = selection.first),
        ),
        if (_locked)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              'Arah dana terkunci karena tipe ini sudah dipakai jadwal.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 14),
        _ChoiceLabel('Jenis nominal'),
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
          }),
        ),
        const SizedBox(height: 14),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Tipe cicilan ber-tenor'),
          subtitle: Text(
            _locked
                ? 'Status tenor terkunci karena tipe sudah digunakan.'
                : 'Jadwal berulang dan berakhir setelah beberapa periode.',
          ),
          value: _tenorOn,
          onChanged: _locked
              ? null
              : (value) => setState(() {
                  _tenorOn = value;
                  if (value) _repeat = true;
                }),
        ),
        if (_tenorOn)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: StepperInput(
              label: 'Jumlah periode bawaan',
              value: _tenor,
              min: 2,
              max: 60,
              onChanged: (value) => setState(() => _tenor = value),
            ),
          ),
        if (!_tenorOn)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Berulang secara bawaan'),
            value: _repeat,
            onChanged: (value) => setState(() => _repeat = value),
          ),
        DropdownButtonFormField<ScheduleUnit>(
          initialValue: _unit,
          decoration: const InputDecoration(labelText: 'Satuan pengulangan'),
          items: const [
            DropdownMenuItem(value: ScheduleUnit.day, child: Text('Hari')),
            DropdownMenuItem(value: ScheduleUnit.week, child: Text('Minggu')),
            DropdownMenuItem(value: ScheduleUnit.month, child: Text('Bulan')),
            DropdownMenuItem(value: ScheduleUnit.year, child: Text('Tahun')),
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
          label: 'Interval bawaan',
          value: _every,
          min: 1,
          max: 60,
          onChanged: (value) => setState(() {
            _every = value;
            _rem = clampRem(_rem, remMax(_unit, _every));
          }),
        ),
        const SizedBox(height: 14),
        _ChoiceLabel('Pengingat bawaan'),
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
        const SizedBox(height: 14),
        SegmentedButton<Exec>(
          segments: const [
            ButtonSegment(value: Exec.manual, label: Text('Manual')),
            ButtonSegment(value: Exec.auto, label: Text('Otomatis')),
          ],
          selected: {_mode == EntryMode.fixed ? _exec : Exec.manual},
          onSelectionChanged: _mode == EntryMode.fixed
              ? (selection) => setState(() {
                  _exec = selection.first;
                  if (_exec == Exec.auto) {
                    _rem = clampRem([..._rem, 0], remMax(_unit, _every));
                  }
                })
              : null,
        ),
        TextField(
          controller: _hint,
          maxLength: 100,
          decoration: const InputDecoration(
            labelText: 'Petunjuk nama (opsional)',
            hintText: 'Contoh: Listrik, air, internet',
          ),
        ),
        if (_serverError != null) ...[
          const SizedBox(height: 10),
          Text(
            _serverError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (type != null && type.usageCount > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Dipakai oleh ${type.usageCount} jadwal. Arah dana dan status tenor tidak dapat diubah.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _ChoiceLabel extends StatelessWidget {
  const _ChoiceLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: Theme.of(context).textTheme.bodySmall
        ?.copyWith(fontWeight: FontWeight.w600),
  );
}
