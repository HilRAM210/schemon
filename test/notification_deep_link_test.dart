/// Deep-link notifikasi: uraian tautan `schemon://entry/<id>` dan aksi
/// `overdue_digest` tanpa jadwal yang berpindah ke tab Jadwal filter
/// "Terlambat".
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/app/notification_deep_link.dart';
import 'package:schemon/app/routes/app_routes.dart';
import 'package:schemon/controllers/auth_controller.dart';
import 'package:schemon/controllers/entries_controller.dart';
import 'package:schemon/controllers/shell_controller.dart';
import 'package:schemon/models/entry.dart';
import 'package:schemon/models/paged_result.dart';
import 'package:schemon/models/query_filters.dart';
import 'package:schemon/models/schedule_type.dart';
import 'package:schemon/services/api_client.dart';
import 'package:schemon/services/auth_service.dart';
import 'package:schemon/services/entries_service.dart';
import 'package:schemon/services/history_service.dart';
import 'package:schemon/services/token_storage.dart';
import 'package:schemon/services/types_service.dart';
import 'package:schemon/services/user_service.dart';

class _StubAuthService implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubStorage implements TokenStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubApiClient implements ApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubUserService implements UserService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubEntriesService implements EntriesService {
  final fetched = <String>[];
  EntryFilter? lastFilter;

  @override
  Future<PagedResult<Entry>> fetchAll(EntryFilter filter) async {
    lastFilter = filter;
    return const PagedResult(items: [], total: 0, limit: 20, offset: 0);
  }

  @override
  Future<Entry> fetch(String id) async {
    fetched.add(id);
    throw Exception('offline');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubTypesService implements TypesService {
  @override
  Future<List<ScheduleType>> fetchAll() async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubHistoryService implements HistoryService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  tearDown(Get.reset);

  group('parseDeepLink', () {
    test('membaca entryId dari schemon://entry/<id>', () {
      expect(parseDeepLink('schemon://entry/e-123'), ('reminder', 'e-123'));
    });

    test('tanpa id menjadi ringkasan keterlambatan', () {
      expect(parseDeepLink('schemon://entry'), ('overdue_digest', null));
      expect(parseDeepLink('schemon://entry/'), ('overdue_digest', null));
    });

    test('tautan lain diabaikan', () {
      expect(parseDeepLink('https://entry/e-1'), isNull);
      expect(parseDeepLink('schemon://other/e-1'), isNull);
      expect(parseDeepLink('bukan url'), isNull);
    });
  });

  Future<(_StubEntriesService, ShellController, EntriesController)> pumpHome(
    WidgetTester tester,
  ) async {
    final entriesService = _StubEntriesService();
    final auth = AuthController(
      _StubAuthService(),
      _StubStorage(),
      _StubApiClient(),
      _StubUserService(),
    )..status.value = AuthStatus.authenticated;
    final shell = ShellController();
    final entries = EntriesController(
      entriesService,
      _StubTypesService(),
      _StubHistoryService(),
    );
    Get.put<AuthController>(auth);
    Get.put<ShellController>(shell);
    Get.put<EntriesController>(entries);
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.home,
        getPages: [
          GetPage(
            name: AppRoutes.home,
            page: () => const Scaffold(body: Text('HOME')),
          ),
        ],
      ),
    );
    await tester.pump();
    return (entriesService, shell, entries);
  }

  testWidgets('overdue_digest tanpa jadwal pindah tab dan pasang filter', (
    tester,
  ) async {
    final (entriesService, shell, entries) = await pumpHome(tester);

    final future = handleNotificationTap('overdue_digest', null);
    await tester.pump();
    await future;
    await tester.pump();

    expect(shell.tabIndex.value, 1);
    expect(entriesService.lastFilter?.status, 'overdue');
    expect(entries.status.value, 'overdue');
  });

  testWidgets('entryId dipakai untuk mengambil jadwal yang dituju', (
    tester,
  ) async {
    final (entriesService, _, _) = await pumpHome(tester);

    final future = handleNotificationTap('reminder', 'e-42');
    await tester.pump();
    await future;
    await tester.pump();

    expect(entriesService.fetched, ['e-42']);
  });
}
