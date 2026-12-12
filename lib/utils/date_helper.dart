/// Konversi tanggal, label tampilan, dan perhitungan periode jadwal.
library;

import '../models/enums.dart';

String toYmd(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

DateTime fromYmd(String value) => DateTime.parse(value);

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

const List<String> _hari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];
const List<String> _bulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];
const List<String> _bulanPendek = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Format panjang, mis. "Jumat, 12 Desember 2026".
String formatLongDate(DateTime date) =>
    '${_hari[date.weekday - 1]}, ${date.day} ${_bulan[date.month - 1]} ${date.year}';

/// Format pendek, mis. "12 Des 2026".
String formatShortDate(DateTime date) =>
    '${date.day} ${_bulanPendek[date.month - 1]} ${date.year}';

/// Label grup daftar jadwal: "Terlambat", "Hari Ini", "Besok", atau tanggal.
String dueGroupLabel(DateTime due, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final target = dateOnly(due);
  if (target.isBefore(today)) return 'Terlambat';
  if (isSameDay(target, today)) return 'Hari Ini';
  if (isSameDay(target, today.add(const Duration(days: 1)))) return 'Besok';
  return formatShortDate(target);
}

/// Label grup daftar riwayat: "Hari Ini", "Kemarin", atau tanggal.
String historyGroupLabel(DateTime date, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final target = dateOnly(date);
  if (isSameDay(target, today)) return 'Hari Ini';
  if (isSameDay(target, today.subtract(const Duration(days: 1)))) {
    return 'Kemarin';
  }
  return formatShortDate(target);
}

/// Sapaan pembuka layar beranda sesuai waktu setempat.
String greeting({DateTime? now}) {
  final hour = (now ?? DateTime.now()).hour;
  if (hour < 11) return 'Selamat pagi';
  if (hour < 15) return 'Selamat siang';
  if (hour < 18) return 'Selamat sore';
  return 'Selamat malam';
}

int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// Maju satu periode dari [due] dengan aturan anchorDay: tanggal asli
/// dipertahankan bila memungkinkan, melebihi akhir bulan dikunci ke tanggal
/// terakhir (31 Jan -> 28 Feb -> 31 Mar).
DateTime addInterval(DateTime due, ScheduleUnit unit, int every, {int? anchorDay}) {
  switch (unit) {
    case ScheduleUnit.day:
      return due.add(Duration(days: every));
    case ScheduleUnit.week:
      return due.add(Duration(days: 7 * every));
    case ScheduleUnit.month:
      final totalMonths = due.month - 1 + every;
      final year = due.year + totalMonths ~/ 12;
      final month = totalMonths % 12 + 1;
      final day = (anchorDay ?? due.day).clamp(1, daysInMonth(year, month));
      return DateTime(year, month, day.toInt());
    case ScheduleUnit.year:
      final year = due.year + every;
      final day = (anchorDay ?? due.day).clamp(1, daysInMonth(year, due.month));
      return DateTime(year, due.month, day.toInt());
  }
}

/// Panjang interval dalam hari (kasar, untuk batas pengingat).
int intervalDays(ScheduleUnit unit, int every) => switch (unit) {
  ScheduleUnit.day => every,
  ScheduleUnit.week => 7 * every,
  ScheduleUnit.month => 30 * every,
  ScheduleUnit.year => 365 * every,
};

/// Batas hari pengingat terjauh; pengingat tidak boleh melewati panjang
/// interval (mis. jadwal tiap minggu paling awal H-6).
int remMax(ScheduleUnit unit, int every) =>
    (intervalDays(unit, every) - 1).clamp(0, 7);

/// Normalisasi daftar pengingat: buang nilai di luar 0..[max], unik, urut
/// menurun sesuai konvensi API (mis. [3, 1, 0]).
List<int> clampRem(List<int> rem, int max) {
  final values = rem.where((d) => d >= 0 && d <= max).toSet().toList();
  values.sort((a, b) => b.compareTo(a));
  return values;
}

/// Hitung status jadwal tanpa server (dipakai tampilan offline).
EntryStatus computeStatus({
  required DateTime dueDate,
  bool completed = false,
  DateTime? stopped,
  DateTime? now,
}) {
  if (completed || stopped != null) return EntryStatus.done;
  final today = dateOnly(now ?? DateTime.now());
  final due = dateOnly(dueDate);
  if (due.isBefore(today)) return EntryStatus.overdue;
  if (isSameDay(due, today)) return EntryStatus.today;
  if (due.difference(today).inDays <= 3) return EntryStatus.soon;
  return EntryStatus.upcoming;
}
