/// Banner offline muncul saat status offline aktif, tombol "Coba lagi"
/// memanggil refresh, dan hilang lagi saat koneksi kembali.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/services/connectivity_state.dart';
import 'package:schemon/views/widgets/offline_banner.dart';

void main() {
  tearDown(Get.reset);

  testWidgets(
    'banner tampil saat offline dan tombol Coba lagi memicu refresh',
    (tester) async {
      final connectivity = ConnectivityState();
      var retries = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OfflineBanner(
              connectivity: connectivity,
              onRetry: () => retries++,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Mode offline, menampilkan data terakhir'),
        findsNothing,
      );

      connectivity.isOffline.value = true;
      await tester.pump();
      expect(
        find.text('Mode offline, menampilkan data terakhir'),
        findsOneWidget,
      );

      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      expect(retries, 1);

      connectivity.isOffline.value = false;
      await tester.pump();
      expect(
        find.text('Mode offline, menampilkan data terakhir'),
        findsNothing,
      );
    },
  );

  testWidgets('tombol nonaktif saat refresh sedang berjalan', (tester) async {
    final connectivity = ConnectivityState()..isOffline.value = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OfflineBanner(
            connectivity: connectivity,
            onRetry: () {},
            retrying: true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Memuat…'), findsOneWidget);
    expect(
      tester.widget<TextButton>(find.byType(TextButton)).onPressed,
      isNull,
    );
  });
}
