import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/utils/date_helper.dart';

void main() {
  group('addInterval', () {
    test('bulan dengan anchorDay 31: Jan 31 -> Feb 28 -> Mar 31', () {
      final jan31 = DateTime(2026, 1, 31);
      final feb = addInterval(jan31, ScheduleUnit.month, 1, anchorDay: 31);
      expect(feb, DateTime(2026, 2, 28));
      final mar = addInterval(feb, ScheduleUnit.month, 1, anchorDay: 31);
      expect(mar, DateTime(2026, 3, 31));
    });

    test('mingguan maju 7 hari kali every', () {
      final due = DateTime(2026, 12, 1);
      expect(addInterval(due, ScheduleUnit.week, 2), DateTime(2026, 12, 15));
    });

    test('tahunan mempertahankan tanggal termasuk kabisat', () {
      final due = DateTime(2024, 2, 29);
      expect(addInterval(due, ScheduleUnit.year, 1), DateTime(2025, 2, 28));
    });
  });

  group('remMax', () {
    test('jadwal mingguan paling awal H-6', () {
      expect(remMax(ScheduleUnit.week, 1), 6);
    });

    test('bulanan maksimal H-7', () {
      expect(remMax(ScheduleUnit.month, 1), 7);
    });

    test('harian tidak bisa pengingat', () {
      expect(remMax(ScheduleUnit.day, 1), 0);
    });

    test('jadwal sekali jalan leluasa sampai H-7', () {
      expect(remMax(ScheduleUnit.day, 1, repeat: false), 7);
    });
  });

  group('clampRem', () {
    test('membuang nilai di luar batas, unik, dan urut menurun', () {
      expect(clampRem([0, 1, 3, 3, 9, -1], 7), [3, 1, 0]);
    });
  });

  group('label tanggal', () {
    final now = DateTime(2026, 12, 12, 9);

    test('dueGroupLabel', () {
      expect(dueGroupLabel(DateTime(2026, 12, 10), now: now), 'Terlambat');
      expect(dueGroupLabel(DateTime(2026, 12, 12), now: now), 'Hari Ini');
      expect(dueGroupLabel(DateTime(2026, 12, 13), now: now), 'Besok');
      expect(dueGroupLabel(DateTime(2026, 12, 20), now: now), '20 Desember');
    });

    test('historyGroupLabel', () {
      expect(historyGroupLabel(DateTime(2026, 12, 12), now: now), 'Hari Ini');
      expect(historyGroupLabel(DateTime(2026, 12, 11), now: now), 'Kemarin');
    });

    test('greeting', () {
      expect(greeting(now: DateTime(2026, 12, 12, 7)), 'Selamat pagi');
      expect(greeting(now: DateTime(2026, 12, 12, 12)), 'Selamat siang');
      expect(greeting(now: DateTime(2026, 12, 12, 16)), 'Selamat sore');
      expect(greeting(now: DateTime(2026, 12, 12, 20)), 'Selamat malam');
    });
  });

  group('relativeDueLabel', () {
    final now = DateTime(2026, 12, 12);

    test('label relatif jatuh tempo', () {
      expect(
        relativeDueLabel(DateTime(2026, 12, 9), now: now),
        'Terlambat 3 hari',
      );
      expect(relativeDueLabel(DateTime(2026, 12, 12), now: now), 'Hari ini');
      expect(relativeDueLabel(DateTime(2026, 12, 13), now: now), 'Besok');
      expect(
        relativeDueLabel(DateTime(2026, 12, 24), now: now),
        '12 hari lagi',
      );
      expect(
        relativeDueLabel(DateTime(2027, 3, 1), now: now),
        'Sekitar 3 bulan lagi',
      );
    });
  });

  group('format tanggal tampilan', () {
    test('formatDayDate dan formatGroupDate', () {
      final date = DateTime(2026, 12, 12);
      expect(formatDayDate(date), 'Sab, 12 Des');
      expect(formatGroupDate(date, now: date), '12 Desember');
      expect(
        formatGroupDate(DateTime(2025, 12, 12), now: date),
        '12 Desember 2025',
      );
    });

    test('repeatLabel', () {
      expect(repeatLabel(ScheduleUnit.month, 1), 'setiap bulan');
      expect(repeatLabel(ScheduleUnit.week, 3), 'setiap 3 minggu');
    });

    test('everyLabel dan remLabel ala prototipe', () {
      expect(everyLabel(ScheduleUnit.month, 1), 'Tiap bulan');
      expect(everyLabel(ScheduleUnit.day, 3), 'Tiap 3 hari');
      expect(remLabel([3, 1, 0]), 'H-3, H-1, H-0');
      expect(remLabel([]), 'Tanpa pengingat');
    });
  });

  group('computeStatus', () {
    final now = DateTime(2026, 12, 12);

    test('terlambat, hari ini, segera, dan terjadwal', () {
      expect(
        computeStatus(dueDate: DateTime(2026, 12, 10), now: now),
        EntryStatus.overdue,
      );
      expect(
        computeStatus(dueDate: DateTime(2026, 12, 12), now: now),
        EntryStatus.today,
      );
      expect(
        computeStatus(dueDate: DateTime(2026, 12, 14), now: now),
        EntryStatus.soon,
      );
      expect(
        computeStatus(dueDate: DateTime(2026, 12, 25), now: now),
        EntryStatus.upcoming,
      );
    });

    test('selesai mengalahkan tanggal', () {
      expect(
        computeStatus(
          dueDate: DateTime(2026, 12, 10),
          completed: true,
          now: now,
        ),
        EntryStatus.done,
      );
      expect(
        computeStatus(
          dueDate: DateTime(2026, 12, 10),
          stopped: DateTime(2026, 12, 1),
          now: now,
        ),
        EntryStatus.done,
      );
    });
  });
}
