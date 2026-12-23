/// Logout local-first: selalu keluar dari perangkat walau offline, FID lokal
/// dilepas, token lama dijadwalkan dicabut ulang, dan hapus akun tetap
/// online-only.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/app/routes/app_routes.dart';
import 'package:schemon/controllers/auth_controller.dart';
import 'package:schemon/models/api_error.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/user.dart';
import 'package:schemon/services/api_client.dart';
import 'package:schemon/services/auth_service.dart';
import 'package:schemon/services/notification_service.dart';
import 'package:schemon/services/token_storage.dart';
import 'package:schemon/services/user_service.dart';

class _MemoryTokenStorage implements TokenStorage {
  String? accessToken;
  String? refreshToken;
  User? user;
  ThemePref? theme;
  bool pendingTheme = false;
  String? pendingLogout;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<void> saveUser(User user) async => this.user = user;

  @override
  Future<User?> readUser() async => user;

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
  Future<void> clear() async {
    accessToken = null;
    refreshToken = null;
    user = null;
    pendingTheme = false;
    // Tema perangkat + pending logout dipertahankan.
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubNotificationService implements NotificationService {
  int unregisterCalls = 0;

  @override
  Future<void> unregisterCurrentDevice() async => unregisterCalls++;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubUserService implements UserService {
  int deleteCalls = 0;
  ApiException? deleteError;

  @override
  Future<void> deleteAccount(String confirm) async {
    deleteCalls++;
    if (deleteError != null) throw deleteError!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body) => ResponseBody.fromString(
  jsonEncode(body),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

ApiClient _api(_FakeAdapter adapter, TokenStorage storage) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://example.test',
      validateStatus: (status) =>
          status != null && status >= 200 && status < 300,
    ),
  )..httpClientAdapter = adapter;
  return ApiClient(storage, dio: dio);
}

FakeAdapterWithNetworkError _offlineAdapter() => FakeAdapterWithNetworkError();

class FakeAdapterWithNetworkError extends _FakeAdapter {
  FakeAdapterWithNetworkError() : super((_) async => throw Exception('x'));

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
    );
  }
}

User _user() => User(
  id: 'u1',
  email: 'u@example.test',
  name: 'Pengguna',
  pictureUrl: null,
  nickname: null,
  theme: ThemePref.dark,
  usdRate: 18400,
  defaultRem: const [3, 1, 0],
  tz: 'Asia/Jakarta',
  createdAt: DateTime(2026, 12, 1),
);

void main() {
  tearDown(Get.reset);

  test('logout offline menyimpan pending revocation dan tema tetap', () async {
    final storage = _MemoryTokenStorage()
      ..refreshToken = 'refresh-old'
      ..accessToken = 'access'
      ..theme = ThemePref.dark
      ..pendingTheme = true;
    final service = AuthService(_api(_offlineAdapter(), storage), storage);

    await service.logout();

    expect(storage.refreshToken, isNull);
    expect(storage.accessToken, isNull);
    expect(storage.theme, ThemePref.dark);
    expect(storage.pendingTheme, isFalse);
    expect(storage.pendingLogout, 'refresh-old');
  });

  test('logout online tidak menyimpan pending revocation', () async {
    final storage = _MemoryTokenStorage()..refreshToken = 'refresh-old';
    final adapter = _FakeAdapter(
      (_) async => _json({
        'data': {'ok': true},
      }),
    );
    final service = AuthService(_api(adapter, storage), storage);

    await service.logout();

    expect(storage.refreshToken, isNull);
    expect(storage.pendingLogout, isNull);
  });

  test('retryPendingLogout mengirim token lama lalu menghapus pending', () async {
    final storage = _MemoryTokenStorage()..pendingLogout = 'refresh-old';
    final requests = <String>[];
    final adapter = _FakeAdapter((options) async {
      requests.add(
        '${options.path} ${options.data is Map ? (options.data as Map)['refreshToken'] : ''}',
      );
      return _json({
        'data': {'ok': true},
      });
    });
    final service = AuthService(_api(adapter, storage), storage);

    await service.retryPendingLogout();

    expect(requests, ['/v1/auth/logout refresh-old']);
    expect(storage.pendingLogout, isNull);
  });

  test('retryPendingLogout offline mempertahankan pending', () async {
    final storage = _MemoryTokenStorage()..pendingLogout = 'refresh-old';
    final service = AuthService(_api(_offlineAdapter(), storage), storage);

    await service.retryPendingLogout();

    expect(storage.pendingLogout, 'refresh-old');
  });

  testWidgets('signOut offline tetap keluar, bersihkan sesi, dan ke login', (
    tester,
  ) async {
    final storage = _MemoryTokenStorage()
      ..refreshToken = 'refresh-old'
      ..accessToken = 'access'
      ..theme = ThemePref.dark;
    final api = _api(_offlineAdapter(), storage);
    final authService = AuthService(api, storage);
    final notifications = _StubNotificationService();
    Get.put<NotificationService>(notifications);
    final auth = AuthController(authService, storage, api, _StubUserService())
      ..status.value = AuthStatus.authenticated;
    auth.user.value = _user();

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.home,
        getPages: [
          GetPage(
            name: AppRoutes.home,
            page: () => const Scaffold(body: Text('HOME')),
          ),
          GetPage(
            name: AppRoutes.login,
            page: () => const Scaffold(body: Text('LOGIN')),
          ),
        ],
      ),
    );
    await tester.pump();

    final signOut = auth.signOut();
    await tester.pump();
    await tester.pumpAndSettle();
    await signOut;

    expect(auth.status.value, AuthStatus.unauthenticated);
    expect(auth.user.value, isNull);
    expect(storage.refreshToken, isNull);
    expect(storage.pendingLogout, 'refresh-old');
    expect(storage.theme, ThemePref.dark);
    expect(notifications.unregisterCalls, 1);
    expect(find.text('LOGIN'), findsOneWidget);
  });

  testWidgets('hapus akun offline gagal dan tidak menghapus sesi lokal', (
    tester,
  ) async {
    final storage = _MemoryTokenStorage()
      ..refreshToken = 'refresh-old'
      ..accessToken = 'access';
    final api = _api(_offlineAdapter(), storage);
    final notifications = _StubNotificationService();
    Get.put<NotificationService>(notifications);
    final users = _StubUserService()
      ..deleteError = const ApiException(
        code: 'NETWORK_ERROR',
        message: 'Tidak ada koneksi.',
      );
    final auth = AuthController(AuthService(api, storage), storage, api, users)
      ..status.value = AuthStatus.authenticated;

    await expectLater(
      auth.deleteAccount('HAPUS'),
      throwsA(isA<ApiException>()),
    );

    expect(auth.status.value, AuthStatus.authenticated);
    expect(storage.refreshToken, 'refresh-old');
    expect(notifications.unregisterCalls, 0);
  });
}
