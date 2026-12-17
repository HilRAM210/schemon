/// Sheet "Hapus semua jadwal": checkbox terkunci selama hitung mundur 10
/// detik, tombol aktif setelah dicentang, lalu memanggil clearData.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/controllers/home_controller.dart';
import 'package:schemon/models/api_error.dart';
import 'package:schemon/services/user_service.dart';
import 'package:schemon/views/home/clear_schedules_sheet.dart';
import 'package:schemon/views/widgets/app_button.dart';

class _StubUserService implements UserService {
  int clearCalls = 0;

  @override
  Future<UserWithStats> fetchMe() async =>
      throw const ApiException(code: 'NETWORK_ERROR', message: 'Offline');

  @override
  Future<String> clearData() async {
    clearCalls++;
    return 'Semua jadwal dihapus';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

AppButton _button(WidgetTester tester, String label) =>
    tester.widget<AppButton>(find.widgetWithText(AppButton, label));

void main() {
  tearDown(Get.reset);

  Future<_StubUserService> openSheet(WidgetTester tester) async {
    final service = _StubUserService();
    final controller = HomeController(service);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () =>
                    showClearSchedulesSheet(context, controller: controller),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return service;
  }

  testWidgets('checkbox terkunci saat hitung mundur lalu bisa dicentang', (
    tester,
  ) async {
    await openSheet(tester);

    expect(find.textContaining('Centang terbuka dalam'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNull);
    expect(_button(tester, 'Hapus Semua').onPressed, isNull);

    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('Centang terbuka dalam'), findsNothing);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNotNull);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(_button(tester, 'Hapus Semua').onPressed, isNotNull);
  });

  testWidgets('submit menghapus semua jadwal lalu sheet tertutup', (
    tester,
  ) async {
    final service = await openSheet(tester);

    await tester.pump(const Duration(seconds: 10));
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await tester.tap(find.widgetWithText(AppButton, 'Hapus Semua'));
    await tester.pumpAndSettle();

    expect(service.clearCalls, 1);
    expect(find.text('Hapus semua jadwal?'), findsNothing);

    // Tunggu toast konfirmasi habis agar tidak ada timer menggantung.
    await tester.pump(const Duration(seconds: 4));
  });
}
