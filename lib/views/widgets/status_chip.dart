/// Chip status jadwal dan tanda "Otomatis" berdasarkan `.chip` prototipe,
/// lengkap dengan titik berdenyut untuk status Terlambat.
library;

import 'package:flutter/material.dart';

import '../../models/enums.dart';
import 'app_pill_chip.dart';

enum StatusChipKind { overdue, today, soon, upcoming, done, stopped, auto }

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.kind, this.label});

  final StatusChipKind kind;
  final String? label;

  /// Konversi status turunan API menjadi jenis chip. Jadwal ber-tenor yang
  /// selesai berlabel "Lunas", selain itu "Selesai".
  factory StatusChip.fromStatus(
    EntryStatus status, {
    bool tenor = false,
    Key? key,
  }) {
    final kind = switch (status) {
      EntryStatus.overdue => StatusChipKind.overdue,
      EntryStatus.today => StatusChipKind.today,
      EntryStatus.soon => StatusChipKind.soon,
      EntryStatus.upcoming => StatusChipKind.upcoming,
      EntryStatus.done => StatusChipKind.done,
    };
    return StatusChip(
      key: key,
      kind: kind,
      label: status == EntryStatus.done && tenor ? 'Lunas' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return switch (kind) {
      StatusChipKind.overdue => AppPillChip(
        label: label ?? 'Terlambat',
        variant: PillChipVariant.danger,
        dot: true,
      ),
      StatusChipKind.today => AppPillChip(
        label: label ?? 'Hari ini',
        variant: PillChipVariant.warn,
      ),
      StatusChipKind.soon => AppPillChip(
        label: label ?? 'Segera',
        variant: PillChipVariant.warn,
      ),
      StatusChipKind.upcoming => AppPillChip(
        label: label ?? 'Terjadwal',
        variant: PillChipVariant.neutral,
      ),
      StatusChipKind.done => AppPillChip(
        label: label ?? 'Selesai',
        variant: PillChipVariant.success,
      ),
      StatusChipKind.stopped => AppPillChip(
        label: label ?? 'Dihentikan',
        variant: PillChipVariant.neutral,
      ),
      StatusChipKind.auto => AppPillChip(
        label: label ?? 'Otomatis',
        variant: PillChipVariant.primary,
        icon: Icons.bolt,
      ),
    };
  }
}
