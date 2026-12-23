/// Layar hapus akun: tombol terkunci sampai hitung mundur selesai, teks
/// konfirmasi "HAPUS", checkbox pemahaman, lalu memanggil server dan kembali
/// ke halaman login.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/app/routes/app_routes.dart';
import 'package:schemon/controllers/auth_controller.dart';
import 'package:schemon/services/api_client.dart';
import 'package:schemon/services/auth_service.dart';
import 'package:schemon/services/notification_service.dart';
import 'package:schemon/services/token_storage.dart';
import 'package:schemon/services/user_service.dart';
import 'package:schemon/views/account/delete_account_page.dart';
import 'package:schemon/views/widgets/app_button.dart';

class _StubAuthService implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubStorage implements TokenStorage {
  @override
  Future<void> clear() async {}

  @override
  Future<void> clearPendingLogoutToken() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubApiClient implements ApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubUserService implements UserService {
  final calls = <String>[];

  @override
  Future<void> deleteAccount(String confirm) async {
    calls.add(confirm);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubNotifications implements NotificationService {
  @override
  Future<void> unregisterCurrentDevice() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

AppButton _button(WidgetTester tester, String label) =>
    tester.widget<AppButton>(find.widgetWithText(AppButton, label));

void main() {
  tearDown(Get.reset);

  Future<_StubUserService> pumpPage(WidgetTester tester) async {
    final users = _StubUserService();
    Get.put<AuthController>(
      AuthController(
        _StubAuthService(),
        _StubStorage(),
        _StubApiClient(),
        users,
      ),
    );
    Get.put<NotificationService>(_StubNotifications());
    await tester.pumpWidget(
      GetMaterialApp(
        home: const DeleteAccountPage(),
        getPages: [
          GetPage(
            name: AppRoutes.login,
            page: () => const Scaffold(body: Text('Halaman Login')),
          ),
        ],
      ),
    );
    await tester.pump();
    return users;
  }

  testWidgets('tombol terkunci saat hitung mundur, lalu aktif setelah valid', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.textContaining('Kolom ini terbuka dalam'), findsOneWidget);
    expect(_button(tester, 'Hapus Akun').onPressed, isNull);

    // Hitung mundur 10 detik selesai -> kolom terbuka.
    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('Kolom ini terbuka dalam'), findsNothing);

    // Isi "hapus" (huruf kecil tetap diterima) + centang persetujuan.
    await tester.enterText(find.byType(TextField), 'hapus');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    expect(_button(tester, 'Hapus Akun').onPressed, isNotNull);
  });

  testWidgets('submit memanggil deleteAccount dan kembali ke login', (
    tester,
  ) async {
    final users = await pumpPage(tester);

    await tester.pump(const Duration(seconds: 10));
    await tester.enterText(find.byType(TextField), 'HAPUS');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await tester.tap(find.widgetWithText(AppButton, 'Hapus Akun'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(users.calls, ['HAPUS']);
    expect(find.text('Halaman Login'), findsOneWidget);
  });
}
