/// Widget Pengaturan saat offline: ganti tema tetap berlaku lokal + info
/// pending, dan dialog logout menjelaskan sesi server dicabut saat online.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/controllers/auth_controller.dart';
import 'package:schemon/controllers/home_controller.dart';
import 'package:schemon/models/api_error.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/user.dart';
import 'package:schemon/services/api_client.dart';
import 'package:schemon/services/auth_service.dart';
import 'package:schemon/services/connectivity_state.dart';
import 'package:schemon/services/token_storage.dart';
import 'package:schemon/services/user_service.dart';
import 'package:schemon/views/home/home_page.dart';

class _MemoryTokenStorage implements TokenStorage {
  ThemePref? theme;
  bool pendingTheme = false;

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
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeUserService implements UserService {
  _FakeUserService(this.user, this.stats);

  final User user;
  final UserStats stats;
  int updateCalls = 0;

  @override
  Future<UserWithStats> fetchMe() async =>
      UserWithStats(user: user, stats: stats);

  @override
  Future<User> update(request) async {
    updateCalls++;
    throw const ApiException(
      code: 'NETWORK_ERROR',
      message: 'Tidak ada koneksi.',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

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

User _user() => User(
  id: 'u1',
  email: 'u@example.test',
  name: 'Pengguna',
  pictureUrl: null,
  nickname: 'Budi',
  theme: ThemePref.light,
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

void main() {
  tearDown(Get.reset);

  testWidgets('tema tetap bisa diganti offline dan memberi info pending', (
    tester,
  ) async {
    final storage = _MemoryTokenStorage();
    Get.put<TokenStorage>(storage);
    final controller = HomeController(_FakeUserService(_user(), _stats()));
    Get.put<HomeController>(controller);
    Get.put<AuthController>(
      AuthController(
        _StubAuthService(),
        _StubStorage(),
        _StubApiClient(),
        _StubUserService(),
      ),
    );
    Get.put<ConnectivityState>(ConnectivityState()..isOffline.value = true);

    await tester.pumpWidget(const GetMaterialApp(home: HomePage()));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Gelap'));
    await tester.pump();
    await tester.tap(find.text('Gelap'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(controller.theme.value, ThemePref.dark);
    expect(controller.themePending.value, isTrue);
    expect(storage.theme, ThemePref.dark);
    expect(storage.pendingTheme, isTrue);
    expect(
      find.textContaining('akan disinkronkan saat online'),
      findsOneWidget,
    );

    // Tunggu toast info (long = 6 detik) habis agar tidak ada timer menggantung.
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('dialog logout offline menyebut sesi dicabut saat online', (
    tester,
  ) async {
    Get.put<TokenStorage>(_MemoryTokenStorage());
    Get.put<HomeController>(
      HomeController(_FakeUserService(_user(), _stats())),
    );
    Get.put<AuthController>(
      AuthController(
        _StubAuthService(),
        _StubStorage(),
        _StubApiClient(),
        _StubUserService(),
      ),
    );
    Get.put<ConnectivityState>(ConnectivityState()..isOffline.value = true);

    await tester.pumpWidget(const GetMaterialApp(home: HomePage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Keluar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.textContaining('sesi di server dicabut saat tersambung'),
      findsOneWidget,
    );

    await tester.tap(find.text('Batal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  });
}
