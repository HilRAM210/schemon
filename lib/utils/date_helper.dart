/// Konversi tanggal, label tampilan, dan perhitungan periode jadwal.
library;

import '../models/enums.dart';

/// Senin pada minggu tanggal [date].
DateTime mondayOf(DateTime date) =>
    dateOnly(date).subtract(Duration(days: date.weekday - 1));

/// Selisih hari [a] - [b] (negatif bila [a] lebih awal).
int diffDays(DateTime a, DateTime b) =>
    dateOnly(a).difference(dateOnly(b)).inDays;

/// Nama bulan dan tahun, mis. "Desember 2026".
String formatMonthYear(DateTime date) =>
    '${_bulan[date.month - 1]} ${date.year}';

/// Hari dan tanggal tanpa tahun, mis. "Kamis, 17 Desember".
String formatWeekdayDate(DateTime date) =>
    '${_hari[date.weekday - 1]}, ${date.day} ${_bulan[date.month - 1]}';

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
const List<String> _hariPendek = [
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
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

/// Format kartu jadwal, mis. "Sen, 12 Des".
String formatDayDate(DateTime date) =>
    '${_hariPendek[date.weekday - 1]}, ${date.day} ${_bulanPendek[date.month - 1]}';

/// Format grup daftar, mis. "12 Desember" (tahun ditambahkan bila bukan
/// tahun berjalan).
String formatGroupDate(DateTime date, {DateTime? now}) {
  final base = '${date.day} ${_bulan[date.month - 1]}';
  return date.year == (now ?? DateTime.now()).year
      ? base
      : '$base ${date.year}';
}

/// Label pengulangan, mis. "setiap bulan" atau "setiap 3 hari".
String repeatLabel(ScheduleUnit unit, int every) {
  final name = switch (unit) {
    ScheduleUnit.day => 'hari',
    ScheduleUnit.week => 'minggu',
    ScheduleUnit.month => 'bulan',
    ScheduleUnit.year => 'tahun',
  };
  return every == 1 ? 'setiap $name' : 'setiap $every $name';
}

/// Label relatif jatuh tempo, mis. "Terlambat 3 hari", "Hari ini", "Besok",
/// atau "12 hari lagi".
String relativeDueLabel(DateTime due, {DateTime? now}) {
  final diff = dateOnly(due).difference(dateOnly(now ?? DateTime.now())).inDays;
  if (diff < 0) return 'Terlambat ${-diff} hari';
  if (diff == 0) return 'Hari ini';
  if (diff == 1) return 'Besok';
  if (diff <= 45) return '$diff hari lagi';
  return 'Sekitar ${(diff / 30).round()} bulan lagi';
}

/// Label grup daftar jadwal: "Terlambat", "Hari Ini", "Besok", atau tanggal
/// panjang (tahun ditambahkan bila bukan tahun berjalan).
String dueGroupLabel(DateTime due, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final target = dateOnly(due);
  if (target.isBefore(today)) return 'Terlambat';
  if (isSameDay(target, today)) return 'Hari Ini';
  if (isSameDay(target, today.add(const Duration(days: 1)))) return 'Besok';
  return formatGroupDate(target, now: today);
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
DateTime addInterval(
  DateTime due,
  ScheduleUnit unit,
  int every, {
  int? anchorDay,
}) {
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

/// Label interval ala prototipe, mis. "Tiap bulan" atau "Tiap 3 bulan".
String everyLabel(ScheduleUnit unit, int every) {
  final name = switch (unit) {
    ScheduleUnit.day => 'hari',
    ScheduleUnit.week => 'minggu',
    ScheduleUnit.month => 'bulan',
    ScheduleUnit.year => 'tahun',
  };
  return every == 1 ? 'Tiap $name' : 'Tiap $every $name';
}

/// Label daftar pengingat, mis. "H-3, H-1, H-0" atau "Tanpa pengingat".
String remLabel(List<int> days) =>
    days.isEmpty ? 'Tanpa pengingat' : days.map((day) => 'H-$day').join(', ');

/// Panjang interval dalam hari (kasar, untuk batas pengingat; bulan = 28
/// hari seperti prototipe).
int intervalDays(ScheduleUnit unit, int every) => switch (unit) {
  ScheduleUnit.day => every,
  ScheduleUnit.week => 7 * every,
  ScheduleUnit.month => 28 * every,
  ScheduleUnit.year => 365 * every,
};

/// Batas hari pengingat terjauh; pengingat tidak boleh melewati panjang
/// interval (mis. jadwal tiap minggu paling awal H-6). Jadwal sekali jalan
/// tidak terikat interval, jadi leluasa sampai H-7.
int remMax(ScheduleUnit unit, int every, {bool repeat = true}) =>
    repeat ? (intervalDays(unit, every) - 1).clamp(0, 7) : 7;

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
