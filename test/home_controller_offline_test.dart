/// Perilaku offline HomeController: profil dari snapshot/sesi, tema
/// local-first dengan pending sync, dan pesan write ramah saat offline.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/controllers/auth_controller.dart';
import 'package:schemon/controllers/home_controller.dart';
import 'package:schemon/models/api_error.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/inputs.dart';
import 'package:schemon/models/user.dart';
import 'package:schemon/services/api_client.dart';
import 'package:schemon/services/auth_service.dart';
import 'package:schemon/services/offline_store.dart';
import 'package:schemon/services/token_storage.dart';
import 'package:schemon/services/user_service.dart';

class _MemoryTokenStorage implements TokenStorage {
  ThemePref? theme;
  bool pendingTheme = false;
  String? pendingLogout;

  @override
  Future<void> saveTheme(ThemePref pref) async => theme = pref;

  @override
  Future<ThemePref?> readTheme() async => theme;

  @override
  Future<bool> readThemePending() async => pendingTheme;

  @override
  Future<void> saveThemePending(bool pending) async => pendingTheme = pending;

  @override
  Future<void> clearThemePending() async => pendingTheme = false;

  @override
  Future<String?> readPendingLogoutToken() async => pendingLogout;

  @override
  Future<void> savePendingLogoutToken(String refreshToken) async =>
      pendingLogout = refreshToken;

  @override
  Future<void> clearPendingLogoutToken() async => pendingLogout = null;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MemoryOfflineStore implements OfflineStore {
  final resources = <String, List<Map<String, dynamic>>>{};

  @override
  Future<void> replaceResource(
    String resource,
    Map<String, Map<String, dynamic>> items, {
    bool complete = true,
  }) async {
    resources[resource] = items.values.toList();
  }

  @override
  Future<List<Map<String, dynamic>>> readResource(String resource) async =>
      resources[resource] ?? const [];

  @override
  Future<DateTime?> syncedAt(String resource) async => null;

  @override
  Future<void> clear() async => resources.clear();
}

class _FakeUserService implements UserService {
  UserWithStats? fetchResult;
  ApiException? fetchError;
  User? updateResult;
  ApiException? updateError;
  final updates = <UpdateMeRequest>[];

  @override
  Future<UserWithStats> fetchMe() async {
    if (fetchError != null) throw fetchError!;
    return fetchResult!;
  }

  @override
  Future<User> update(UpdateMeRequest request) async {
    updates.add(request);
    if (updateError != null) throw updateError!;
    return updateResult!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubAuthService implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubApiClient implements ApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubUserServiceForAuth implements UserService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

User _user({String id = 'u1', ThemePref theme = ThemePref.light}) => User(
  id: id,
  email: 'u@example.test',
  name: 'Pengguna',
  pictureUrl: null,
  nickname: null,
  theme: theme,
  usdRate: 18400,
  defaultRem: const [3, 1, 0],
  tz: 'Asia/Jakarta',
  createdAt: DateTime(2026, 12, 1),
);

UserStats _stats() => UserStats(
  activeSchedules: 4,
  types: 3,
  history: 12,
  usdRateUpdatedAt: DateTime(2026, 12, 18),
);

const _network = ApiException(
  code: 'NETWORK_ERROR',
  message: 'Tidak ada koneksi. Coba lagi setelah tersambung.',
);

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
  await tester.pump();
}

void main() {
  tearDown(Get.reset);

  testWidgets('offline memakai snapshot profil terakhir', (tester) async {
    await _pumpApp(tester);
    final storage = _MemoryTokenStorage();
    Get.put<TokenStorage>(storage);
    final store = _MemoryOfflineStore();
    await store.replaceResource('profile', {
      'me': {
        'user': _user(theme: ThemePref.dark).toJson(),
        'stats': _stats().toJson(),
      },
    });
    final service = _FakeUserService()..fetchError = _network;
    final controller = HomeController(service, offlineStore: store);

    await controller.load();

    expect(controller.user.value?.id, 'u1');
    expect(controller.stats.value?.history, 12);
    expect(controller.errorMessage.value, isNull);
    expect(controller.isLoading.value, isFalse);
  });

  testWidgets('offline tanpa snapshot memakai user dari sesi', (tester) async {
    await _pumpApp(tester);
    Get.put<TokenStorage>(_MemoryTokenStorage());
    final auth = AuthController(
      _StubAuthService(),
      _MemoryTokenStorage(),
      _StubApiClient(),
      _StubUserServiceForAuth(),
    )..user.value = _user(id: 'sesi');
    Get.put<AuthController>(auth);
    final service = _FakeUserService()..fetchError = _network;
    final controller = HomeController(
      service,
      offlineStore: _MemoryOfflineStore(),
    );

    await controller.load();

    expect(controller.user.value?.id, 'sesi');
    expect(controller.errorMessage.value, isNull);
  });

  testWidgets('ganti tema offline tetap berlaku dan ditandai pending', (
    tester,
  ) async {
    await _pumpApp(tester);
    final storage = _MemoryTokenStorage();
    Get.put<TokenStorage>(storage);
    final service = _FakeUserService()..updateError = _network;
    final controller = HomeController(service)..theme.value = ThemePref.system;

    final ok = await controller.setTheme(ThemePref.dark);

    expect(ok, isTrue);
    expect(controller.theme.value, ThemePref.dark);
    expect(controller.themePending.value, isTrue);
    expect(storage.theme, ThemePref.dark);
    expect(storage.pendingTheme, isTrue);
  });

  testWidgets('tema pending dikirim saat load online berikutnya', (
    tester,
  ) async {
    await _pumpApp(tester);
    final storage = _MemoryTokenStorage()
      ..theme = ThemePref.dark
      ..pendingTheme = true;
    Get.put<TokenStorage>(storage);
    final updatedUser = _user(theme: ThemePref.dark);
    final service = _FakeUserService()
      ..fetchResult = UserWithStats(user: updatedUser, stats: _stats())
      ..updateResult = updatedUser;
    final controller = HomeController(service);

    await controller.load();

    expect(service.updates.map((r) => r.theme), [ThemePref.dark]);
    expect(controller.themePending.value, isFalse);
    expect(storage.pendingTheme, isFalse);
    expect(controller.theme.value, ThemePref.dark);
  });

  testWidgets('write pengaturan offline memberi pesan ramah', (tester) async {
    await _pumpApp(tester);
    Get.put<TokenStorage>(_MemoryTokenStorage());
    final service = _FakeUserService()..updateError = _network;
    final controller = HomeController(service);

    final ok = await controller.setNickname('Budi');

    expect(ok, isFalse);
    expect(controller.errorMessage.value, HomeController.offlineWriteMessage);
  });
}
