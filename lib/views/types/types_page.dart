/// Tab Tipe dan sheet editor tipe sesuai prototipe: kartu tipe berisi ringkas
/// pengaturan, grid ikon/warna, dan aturan kunci tipe yang dipakai jadwal.
library;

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
import '../widgets/app_content_width.dart';
import '../widgets/app_segmented.dart';
import '../widgets/app_switch.dart';
import '../widgets/app_select.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_toast.dart';
import '../widgets/fade_up.dart';
import '../widgets/pressable.dart';
import '../widgets/reminder_chips.dart';
import '../widgets/skeleton.dart';
import '../widgets/stepper_input.dart';
import '../widgets/state_view.dart';
import '../widgets/type_icon.dart';

class TypesPage extends StatelessWidget {
  const TypesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TypesController>();
    final theme = Theme.of(context);
    return SafeArea(
      child: AppContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tipe Jadwal',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Text(
                    'Kelompok jadwal beserta pengaturan bawaannya.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Tipe Baru',
                    icon: Icons.add,
                    expanded: true,
                    onPressed: () => _showTypeForm(context, controller),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value && controller.types.isEmpty) {
                  return ListView(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    children: [
                      for (var i = 0; i < 5; i++) const SkeletonTypeCard(),
                    ],
                  );
                }
                if (controller.errorMessage.value != null &&
                    controller.types.isEmpty) {
                  return StateView.error(
                    controller.errorMessage.value!,
                    onRetry: controller.load,
                  );
                }
                if (controller.types.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: controller.load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 80),
                        StateView.empty(
                          'Belum ada tipe. Buat tipe pertamamu, misalnya Cicilan '
                          'atau Gaji.',
                          icon: Icons.widgets_outlined,
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: controller.load,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    itemCount:
                        controller.types.length +
                        (controller.errorMessage.value != null ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (controller.errorMessage.value != null && index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            controller.errorMessage.value!,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        );
                      }
                      final type =
                          controller.types[index -
                              (controller.errorMessage.value != null ? 1 : 0)];
                      return Padding(
                        key: ValueKey(type.id),
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _TypeCard(
                          type: type,
                          index:
                              index -
                              (controller.errorMessage.value != null ? 1 : 0),
                          onTap: () =>
                              _showTypeForm(context, controller, type: type),
                          onToggle: (active) =>
                              _toggleType(context, controller, type, active),
                        ),
                      );
                    },
                  ),
                );
              }),
            ),
          ],
        ),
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
    final errorText = ValueNotifier<String?>(null);
    final result = await showAppBottomSheet<_TypeFormResult>(
      context: context,
      title: type == null ? 'Tipe Baru' : 'Edit Tipe',
      subtitle: '* Wajib diisi',
      builder: (_) => _TypeForm(
        key: formKey,
        controller: controller,
        type: type,
        saving: saving,
        errorText: errorText,
      ),
      footer: Builder(
        builder: (sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<String?>(
              valueListenable: errorText,
              builder: (context, message, _) => message == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        message,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
            ),
            Row(
              children: [
                if (type != null) ...[
                  Expanded(
                    child: Obx(
                      () => AppButton(
                        label: 'Hapus',
                        icon: Icons.delete_outline,
                        variant: AppButtonVariant.danger,
                        loading: saving.value,
                        onPressed: type.usageCount == 0
                            ? () => _confirmDelete(
                                context,
                                sheetContext,
                                controller,
                                type,
                                saving,
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: Obx(
                    () => AppButton(
                      label: type == null ? 'Buat Tipe' : 'Simpan Tipe',
                      icon: Icons.check,
                      loading: saving.value,
                      onPressed: () => formKey.currentState?.submit(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    saving.close();
    errorText.dispose();
    await _syncEntryTypes();
    if (!context.mounted || result == null) return;
    switch (result) {
      case _TypeFormResult.saved:
        showAppToast(
          context,
          type == null ? 'Tipe baru dibuat' : 'Tipe diperbarui',
        );
      case _TypeFormResult.cancelled:
        break;
    }
  }

  /// Konfirmasi hapus tampil menumpuk di atas form; hapus berarti tutup
  /// keduanya, batal berarti kembali ke form dengan isian utuh.
  Future<void> _confirmDelete(
    BuildContext rootContext,
    BuildContext sheetContext,
    TypesController controller,
    ScheduleType type,
    RxBool saving,
  ) async {
    final confirmed = await showAppBottomSheet<bool>(
      context: sheetContext,
      title: 'Hapus tipe ini?',
      subtitle: 'Tipe “${type.name}” akan dihapus permanen.',
      builder: (_) => const Text(
        'Jadwal yang memakai tipe ini tidak terpengaruh, tetapi tipe tidak '
        'bisa dipakai lagi.',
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
    // Tombol form menampilkan loading selama penghapusan berjalan.
    saving.value = true;
    try {
      await controller.deleteType(type.id);
      await _syncEntryTypes();
      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
      if (rootContext.mounted) showAppToast(rootContext, 'Tipe dihapus');
    } on ApiException catch (error) {
      if (rootContext.mounted) {
        showAppToast(rootContext, error.message, long: true);
      }
      await controller.load();
    } catch (_) {
      if (rootContext.mounted) {
        showAppToast(rootContext, 'Tipe gagal dihapus. Coba lagi.', long: true);
      }
    } finally {
      saving.value = false;
    }
  }

  Future<void> _syncEntryTypes() async {
    try {
      await Get.find<EntriesController>().refreshTypes();
    } on ApiException {
      // Daftar tipe akan disegarkan lagi saat jadwal dimuat berikutnya.
    } catch (_) {
      // Sama seperti di atas: kegagalan sinkron tidak menghalangi pengguna.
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
          active ? 'Tipe “${type.name}” aktif' : 'Tipe “${type.name}” nonaktif',
        );
      }
    } on ApiException catch (error) {
      if (context.mounted) showAppToast(context, error.message, long: true);
    } catch (_) {
      if (context.mounted) {
        showAppToast(
          context,
          'Status tipe gagal diubah. Coba lagi.',
          long: true,
        );
      }
    }
  }
}

enum _TypeFormResult { saved, cancelled }

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.type,
    required this.index,
    required this.onTap,
    required this.onToggle,
  });

  final ScheduleType type;
  final int index;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = [
      _modeLabel(type.mode),
      type.repeat ? everyLabel(type.unit, type.every) : 'Sekali',
      if (type.tenorOn) '${type.tenor} periode',
      type.exec == Exec.auto && type.mode == EntryMode.fixed
          ? 'Otomatis'
          : 'Manual',
      remLabel(type.rem),
    ].join(', ');

    return FadeUp(
      index: index,
      child: Pressable(
        onTap: onTap,
        child: Opacity(
          opacity: type.active ? 1 : 0.6,
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TypeIcon.fromType(type, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                type.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            AppSwitch(value: type.active, onChanged: onToggle),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${type.usageCount} jadwal'
                          '${type.active ? '' : ', nonaktif'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 3,
                          children: [
                            _Tag(
                              icon: Icons.lock_outline,
                              label: type.direction == Direction.income
                                  ? 'Pemasukan'
                                  : 'Pengeluaran',
                            ),
                            if (type.tenorOn) const _Tag(label: 'Tenor'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          summary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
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

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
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
    required this.errorText,
    this.type,
  });

  final TypesController controller;
  final ScheduleType? type;
  final RxBool saving;
  final ValueNotifier<String?> errorText;

  @override
  State<_TypeForm> createState() => _TypeFormState();
}

class _TypeFormState extends State<_TypeForm> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  Direction _direction = Direction.expense;
  EntryMode _mode = EntryMode.fixed;
  EntryMode? _prevMode;
  Exec _exec = Exec.manual;
  TypeColor _color = TypeColor.teal;
  String _icon = 'wallet';
  bool _repeat = true;
  bool _tenorOn = false;
  int _tenor = 12;
  int _every = 1;
  ScheduleUnit _unit = ScheduleUnit.month;
  List<int> _rem = [3, 1, 0];
  bool _showLook = false;
  bool _nameInvalid = false;

  bool get _locked => (widget.type?.usageCount ?? 0) > 0;

  @override
  void initState() {
    super.initState();
    final type = widget.type;
    if (type == null) return;
    _name.text = type.name;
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
    _rem = List<int>.from(type.rem);
    _clampRem();
    if (_exec == Exec.auto) _forceFixedMode();
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  /// Otomatis mengunci jenis nominal ke Tetap (sama seperti form jadwal).
  void _forceFixedMode() {
    setState(() {
      if (_exec == Exec.auto && _mode != EntryMode.fixed) {
        _prevMode = _mode;
        _mode = EntryMode.fixed;
      } else if (_exec != Exec.auto && _prevMode != null) {
        _mode = _prevMode!;
        _prevMode = null;
      }
      _clampRem();
    });
  }

  void _clampRem() {
    _rem = clampRem(
      _exec == Exec.auto && !_rem.contains(0) ? [..._rem, 0] : _rem,
      remMax(_unit, _every, repeat: _repeat || _tenorOn),
    );
  }

  Future<void> submit() async {
    if (widget.saving.value) return;
    setState(() {
      _nameInvalid = false;
      widget.errorText.value = null;
    });
    if (validateTypeName(_name.text) != null) {
      setState(() => _nameInvalid = true);
      widget.errorText.value = 'Nama tipe wajib diisi.';
      _nameFocus.requestFocus();
      return;
    }
    widget.saving.value = true;
    try {
      final type = widget.type;
      if (type == null) {
        await widget.controller.createType(
          TypeInput(
            name: _name.text.trim(),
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
            rem: _rem,
          ),
        );
      } else {
        await widget.controller.updateType(
          type.id,
          TypeUpdate(
            name: _name.text.trim(),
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
            rem: _rem,
          ),
        );
      }
      if (mounted) Navigator.of(context).pop(_TypeFormResult.saved);
    } on ApiException catch (error) {
      // 409 TYPE_LOCKED/TYPE_IN_USE dari server: tampilkan pesannya dan
      // segarkan data karena status tipe mungkin sudah berubah.
      if (mounted) widget.errorText.value = error.message;
      await widget.controller.load();
    } catch (_) {
      if (mounted) widget.errorText.value = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      widget.saving.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final type = widget.type;

    return ListView(
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _LookButton(
              icon: _icon,
              color: _color,
              expanded: _showLook,
              onTap: () => setState(() => _showLook = !_showLook),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                label: 'Nama tipe',
                required: true,
                controller: _name,
                focusNode: _nameFocus,
                maxLength: 40,
                hintText: 'Contoh: Cicilan, Gaji, Sewa',
                hasError: _nameInvalid,
                onChanged: (_) {
                  if (_nameInvalid) {
                    setState(() {
                      _nameInvalid = false;
                      widget.errorText.value = null;
                    });
                  }
                },
              ),
            ),
          ],
        ),
        if (_showLook) ...[
          const SizedBox(height: 12),
          _FormGroup(
            child: Column(
              children: [
                const SizedBox(height: 12),
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  // Lebar sel maksimum membuat kolom bertambah di layar lebar
                  // (7 kolom di ponsel, lebih banyak di tablet).
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 46,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 1,
                  ),
                  children: [
                    for (final icon in typeIcons.entries)
                      InkWell(
                        onTap: () => setState(() => _icon = icon.key),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _icon == icon.key
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outlineVariant,
                            ),
                            color: _icon == icon.key
                                ? theme.colorScheme.primary.withValues(
                                    alpha: 0.12,
                                  )
                                : null,
                          ),
                          child: Icon(
                            icon.value,
                            size: 18,
                            color: _icon == icon.key
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  // Wrap: 8 titik warna tetap muat di layar sempit.
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 4,
                    runSpacing: 8,
                    children: [
                      for (final color in TypeColor.values)
                        _ColorDot(
                          color: AppColors.typeColor(color),
                          selected: _color == color,
                          onTap: () => setState(() => _color = color),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        _Heading(
          'Pengaturan utama',
          sub: _locked
              ? 'Tidak bisa diubah karena dipakai ${type?.usageCount} jadwal.'
              : 'Tidak bisa diubah setelah dipakai jadwal.',
        ),
        _FormGroup(
          child: _locked
              ? Column(
                  children: [
                    _LockedRow(
                      label: 'Jenis',
                      value: _direction == Direction.income
                          ? 'Pemasukan'
                          : 'Pengeluaran',
                    ),
                    const _Divider(),
                    _LockedRow(
                      label: 'Pakai tenor',
                      value: _tenorOn ? 'Ya' : 'Tidak',
                    ),
                  ],
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _GroupLabel('Jenis'),
                          const SizedBox(height: 8),
                          AppSegmented<Direction>(
                            options: const [
                              AppSegmentedOption(
                                value: Direction.expense,
                                label: 'Pengeluaran',
                              ),
                              AppSegmentedOption(
                                value: Direction.income,
                                label: 'Pemasukan',
                              ),
                            ],
                            selected: _direction,
                            onChanged: (value) =>
                                setState(() => _direction = value),
                          ),
                        ],
                      ),
                    ),
                    const _Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _GroupLabel('Pakai tenor'),
                                const SizedBox(height: 2),
                                Text(
                                  'Berakhir setelah jumlah periode tertentu, '
                                  'seperti cicilan.',
                                  style: hintStyle,
                                ),
                              ],
                            ),
                          ),
                          AppSwitch(
                            value: _tenorOn,
                            onChanged: (value) => setState(() {
                              _tenorOn = value;
                              if (value) _repeat = true;
                              _clampRem();
                            }),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        _Heading('Pengaturan bawaan', sub: 'Bisa diubah di tiap jadwal.'),
        _FormGroup(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _GroupLabel('Pencatatan'),
                    const SizedBox(height: 8),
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
                      onChanged: (value) {
                        setState(() => _exec = value);
                        _forceFixedMode();
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _exec == Exec.auto
                          ? 'Tercatat otomatis saat jatuh tempo.'
                          : 'Kamu yang menandai saat jatuh tempo.',
                      style: hintStyle,
                    ),
                  ],
                ),
              ),
              const _Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _GroupLabel('Jenis nominal'),
                    const SizedBox(height: 8),
                    AppSegmented<EntryMode>(
                      options: [
                        const AppSegmentedOption(
                          value: EntryMode.fixed,
                          label: 'Tetap',
                        ),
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
                      }),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _exec == Exec.auto
                          ? 'Pencatatan otomatis hanya untuk nominal Tetap.'
                          : switch (_mode) {
                              EntryMode.fixed =>
                                'Jumlahnya sama setiap periode.',
                              EntryMode.estimate =>
                                'Isi nominal sebenarnya saat membayar.',
                              EntryMode.open =>
                                'Nominal diisi saat jadwal diselesaikan.',
                            },
                      style: hintStyle,
                    ),
                  ],
                ),
              ),
              if (_tenorOn) ...[
                const _Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      const Expanded(child: _GroupLabel('Jumlah periode')),
                      StepperInput(
                        value: _tenor,
                        min: 2,
                        max: 60,
                        onChanged: (value) => setState(() => _tenor = value),
                      ),
                    ],
                  ),
                ),
              ],
              if (!_tenorOn) ...[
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
                if (_repeat)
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
              ],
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
                      max: remMax(_unit, _every, repeat: _repeat || _tenorOn),
                      onChanged: (value) => setState(() {
                        _rem = value;
                        _clampRem();
                      }),
                    ),
                    if (remMax(_unit, _every, repeat: _repeat || _tenorOn) <
                        7) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Untuk jadwal ${everyLabel(_unit, _every).toLowerCase()}, '
                        'pengingat ${remMax(_unit, _every, repeat: _repeat || _tenorOn) == 0 ? 'hanya di hari jatuh tempo' : 'paling awal H-${remMax(_unit, _every, repeat: _repeat || _tenorOn)}'}.',
                        style: hintStyle?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_locked) ...[
          const SizedBox(height: 16),
          Text(
            'Tipe yang masih dipakai tidak bisa dihapus. Nonaktifkan saja '
            'lewat daftar tipe.',
            textAlign: TextAlign.center,
            style: hintStyle,
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _unitDropdown() {
    return AppSelect<ScheduleUnit>(
      value: _unit,
      options: const [
        AppSegmentedOption(value: ScheduleUnit.day, label: 'hari'),
        AppSegmentedOption(value: ScheduleUnit.week, label: 'minggu'),
        AppSegmentedOption(value: ScheduleUnit.month, label: 'bulan'),
        AppSegmentedOption(value: ScheduleUnit.year, label: 'tahun'),
      ],
      onChanged: (value) => setState(() {
        _unit = value;
        _clampRem();
      }),
    );
  }
}

class _LookButton extends StatelessWidget {
  const _LookButton({
    required this.icon,
    required this.color,
    required this.expanded,
    required this.onTap,
  });

  final String icon;
  final TypeColor color;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: 'Ganti ikon dan warna',
      expanded: expanded,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            TypeIcon(icon: icon, color: color, size: 48),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Icon(
                  Icons.edit,
                  size: 10,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      // Area sentuh 40px; bulatan warna tetap 32px di tengah.
      child: SizedBox(
        width: 40,
        height: 40,
        child: Center(
          child: AnimatedScale(
            duration: const Duration(milliseconds: 150),
            scale: selected ? 1.1 : 1,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.surface,
                          spreadRadius: 2,
                        ),
                        BoxShadow(color: color, spreadRadius: 4),
                      ]
                    : null,
              ),
              child: selected
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _LockedRow extends StatelessWidget {
  const _LockedRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(child: _GroupLabel(label)),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 14,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, {this.sub});

  final String title;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (sub != null)
            Text(
              sub!,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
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
