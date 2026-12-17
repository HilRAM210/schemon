import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/models/dashboard.dart';
import 'package:schemon/models/entry.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/history_item.dart';
import 'package:schemon/models/notification_data.dart';
import 'package:schemon/models/schedule_type.dart';
import 'package:schemon/models/user.dart';

Map<String, dynamic> normalized(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

void main() {
  group('User', () {
    final json = <String, dynamic>{
      'id': 'a1b2c3',
      'email': 'rizky.pratama@gmail.com',
      'name': 'Rizky Pratama',
      'pictureUrl': 'https://example.com/photo.jpg',
      'nickname': 'Rizky',
      'theme': 'dark',
      'usdRate': 18400,
      'defaultRem': [3, 1, 0],
      'tz': 'Asia/Jakarta',
      'createdAt': '2026-12-11T10:00:00.000Z',
    };

    test('fromJson membaca semua field', () {
      final user = User.fromJson(json);
      expect(user.email, 'rizky.pratama@gmail.com');
      expect(user.theme, ThemePref.dark);
      expect(user.usdRate, 18400.0);
      expect(user.defaultRem, [3, 1, 0]);
      expect(user.nickname, 'Rizky');
    });

    test('toJson roundtrip identik', () {
      final user = User.fromJson(json);
      expect(normalized(user.toJson()), normalized(json));
    });
  });

  group('ScheduleType', () {
    final json = <String, dynamic>{
      'id': 't-bill',
      'name': 'Tagihan',
      'icon': 'receipt-text',
      'color': 'amber',
      'direction': 'out',
      'mode': 'estimate',
      'repeat': true,
      'unit': 'month',
      'every': 1,
      'tenorOn': false,
      'tenor': 12,
      'rem': [3, 1, 0],
      'exec': 'manual',
      'active': true,
      'hint': 'Contoh: Listrik, air, internet',
      'sortOrder': 1,
      'usageCount': 4,
    };

    test('fromJson membaca enum dan daftar pengingat', () {
      final type = ScheduleType.fromJson(json);
      expect(type.color, TypeColor.amber);
      expect(type.direction, Direction.expense);
      expect(type.mode, EntryMode.estimate);
      expect(type.rem, [3, 1, 0]);
      expect(type.tenorOn, false);
    });

    test('toJson roundtrip identik', () {
      final type = ScheduleType.fromJson(json);
      expect(normalized(type.toJson()), normalized(json));
    });
  });

  group('UserStats', () {
    final json = <String, dynamic>{
      'activeSchedules': 12,
      'types': 4,
      'history': 30,
      'usdRateUpdatedAt': '2026-12-16T00:05:00.000Z',
    };

    test('fromJson membaca statistik dan waktu kurs', () {
      final stats = UserStats.fromJson(json);
      expect(stats.activeSchedules, 12);
      expect(stats.usdRateUpdatedAt, DateTime.utc(2026, 12, 16, 0, 5));
    });

    test('toJson roundtrip identik termasuk usdRateUpdatedAt null', () {
      final stats = UserStats.fromJson(json);
      expect(normalized(stats.toJson()), normalized(json));

      final withoutTime = UserStats.fromJson({
        ...json,
        'usdRateUpdatedAt': null,
      });
      expect(withoutTime.usdRateUpdatedAt, isNull);
      expect(
        normalized(withoutTime.toJson()),
        normalized({...json, 'usdRateUpdatedAt': null}),
      );
    });
  });

  group('Entry', () {
    final json = <String, dynamic>{
      'id': 'e-1',
      'typeId': 't-cicil',
      'name': 'Cicilan Motor Vario',
      'amount': 1050000,
      'currency': 'IDR',
      'mode': 'fixed',
      'exec': 'manual',
      'direction': 'out',
      'dueDate': '2026-12-15',
      'repeat': true,
      'unit': 'month',
      'every': 1,
      'anchorDay': 15,
      'tenorTotal': 24,
      'paidCount': 9,
      'completed': false,
      'stopped': null,
      'rem': [3, 1, 0],
      'notes': 'Tenor 24 bulan',
      'autoFrom': '2026-12-12',
      'autoSkip': null,
      'status': 'soon',
      'openAmount': false,
      'createdAt': '2026-12-01T08:30:00.000Z',
      'updatedAt': '2026-12-11T09:00:00.000Z',
      'type': {
        'id': 't-cicil',
        'name': 'Cicilan',
        'icon': 'credit-card',
        'color': 'rose',
        'direction': 'out',
      },
      'skips': [
        {'id': 's-1', 'period': '2026-11-15', 'date': '2026-11-16'},
      ],
      'canUndoSkip': true,
    };

    test('fromJson membaca field wajib dan nullable', () {
      final entry = Entry.fromJson(json);
      expect(entry.name, 'Cicilan Motor Vario');
      expect(entry.dueDate, DateTime(2026, 12, 15));
      expect(entry.tenorTotal, 24);
      expect(entry.stopped, isNull);
      expect(entry.status, EntryStatus.soon);
      expect(entry.type.name, 'Cicilan');
      expect(entry.skips.single.period, DateTime(2026, 11, 15));
      expect(entry.canUndoSkip, isTrue);
    });

    test('needsResumeDate hanya untuk selesai dengan periode lampau', () {
      final entry = Entry.fromJson(json);
      final done = Entry.fromJson({...json, 'completed': true});
      // Belum selesai: cukup diaktifkan lagi tanpa tanggal baru.
      expect(entry.needsResumeDate(DateTime(2027, 1, 1)), isFalse);
      // Selesai dengan periode sudah lewat: wajib pilih tanggal baru.
      expect(done.needsResumeDate(DateTime(2027, 1, 1)), isTrue);
      // Selesai tapi periode masih relevan: jadwal lanjut apa adanya.
      expect(done.needsResumeDate(DateTime(2026, 12, 15)), isFalse);
      expect(done.needsResumeDate(DateTime(2026, 12, 14)), isFalse);
    });

    test('toJson roundtrip identik (tanggal YYYY-MM-DD dipertahankan)', () {
      final entry = Entry.fromJson(json);
      final result = entry.toJson();
      expect(result['dueDate'], '2026-12-15');
      expect(result['autoFrom'], '2026-12-12');
      expect(normalized(result), normalized(json));
    });
  });

  group('HistoryItem', () {
    final json = <String, dynamic>{
      'id': null,
      'entryId': 'e-done',
      'entryName': 'Cicilan HP',
      'typeId': 't-cicil',
      'typeName': 'Cicilan',
      'direction': 'out',
      'date': '2026-12-01',
      'forPeriod': '2026-12-01',
      'amount': 450000,
      'currency': 'IDR',
      'idrAmount': null,
      'auto': false,
      'last': true,
    };

    test('id null untuk baris sintetis tetap aman', () {
      final item = HistoryItem.fromJson(json);
      expect(item.id, isNull);
      expect(item.last, true);
      expect(normalized(item.toJson()), normalized(json));
    });
  });

  group('DashboardData', () {
    final json = <String, dynamic>{
      'window': 14,
      'totals': {
        'out': 2500000,
        'inn': 8500000,
        'nOut': 4,
        'nIn': 1,
        'od': 1,
        'usd': true,
      },
      'month': {'out': 1200000, 'inn': 8500000},
      'attentionCount': 1,
      'attention': <dynamic>[],
      'upcoming': <dynamic>[],
      'autoDone': <dynamic>[],
    };

    test('field inn (bukan in) terbaca sebagai pemasukan', () {
      final data = DashboardData.fromJson(json);
      expect(data.totals.inn, 8500000.0);
      expect(data.totals.out, 2500000.0);
      expect(data.month.inn, 8500000.0);
      expect(normalized(data.toJson()), normalized(json));
    });
  });

  group('NotificationFeed', () {
    final json = <String, dynamic>{
      'items': [
        {
          'id': 'n-1',
          'kind': 'auto_recorded',
          'title': 'Pengingat Schemon',
          'body': 'Langganan Netflix tercatat otomatis',
          'entryId': 'e-1',
          'forPeriod': '2026-12-17',
          'readAt': null,
          'createdAt': '2026-12-17T07:00:00.000Z',
        },
        {
          'id': 'n-2',
          'kind': 'overdue_digest',
          'title': 'Pengingat Schemon',
          'body': '2 jadwal terlambat',
          'entryId': null,
          'forPeriod': '2026-12-17',
          'readAt': '2026-12-17T08:00:00.000Z',
          'createdAt': '2026-12-17T07:00:00.000Z',
        },
      ],
      'unreadCount': 1,
      'total': 2,
    };

    test('fromJson membaca kind, deep-link, dan status baca', () {
      final feed = NotificationFeed.fromJson(json);
      expect(feed.items, hasLength(2));
      expect(feed.items.first.kind, NotificationKind.autoRecorded);
      expect(feed.items.first.entryId, 'e-1');
      expect(feed.items.first.isUnread, isTrue);
      expect(feed.items.last.kind, NotificationKind.overdueDigest);
      expect(feed.items.last.entryId, isNull);
      expect(feed.items.last.isUnread, isFalse);
      expect(feed.unreadCount, 1);
      expect(feed.total, 2);
    });

    test('toJson roundtrip identik', () {
      final feed = NotificationFeed.fromJson(json);
      expect(normalized(feed.toJson()), normalized(json));
    });
  });
}
