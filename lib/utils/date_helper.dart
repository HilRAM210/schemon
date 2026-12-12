/// Konversi tanggal sesuai format `date` API (YYYY-MM-DD).
library;

String toYmd(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

DateTime fromYmd(String value) => DateTime.parse(value);
