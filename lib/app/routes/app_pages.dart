/// Registrasi route + binding GetX per layar.
library;

import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/calendar_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/home_controller.dart';
import '../../controllers/notifications_controller.dart';
import '../../controllers/shell_controller.dart';
import '../../controllers/entries_controller.dart';
import '../../controllers/entry_actions_controller.dart';
import '../../controllers/types_controller.dart';
import '../../repositories/entries_repository.dart';
import '../../repositories/types_repository.dart';
import '../../services/dashboard_service.dart';
import '../../services/offline_store.dart';
import '../../services/offline_sync_service.dart';
import '../../services/entries_service.dart';
import '../../services/history_service.dart';
import '../../services/types_service.dart';

import '../../views/account/delete_account_page.dart';
import '../../views/shell/main_shell.dart';
import '../../views/login/login_page.dart';
import '../../views/splash/splash_page.dart';
import 'app_routes.dart';

class AppPages {
  static const initial = AppRoutes.splash;

  static final pages = <GetPage<dynamic>>[
    GetPage(name: AppRoutes.splash, page: () => const SplashPage()),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<AuthController>(() => Get.find());
      }),
    ),
    GetPage(
      name: AppRoutes.deleteAccount,
      page: () => const DeleteAccountPage(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const MainShell(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<EntriesService>()) {
          Get.put<EntriesService>(EntriesService(Get.find()), permanent: true);
        }
        if (!Get.isRegistered<TypesService>()) {
          Get.put<TypesService>(TypesService(Get.find()), permanent: true);
        }
        if (!Get.isRegistered<DashboardService>()) {
          Get.put<DashboardService>(
            DashboardService(Get.find()),
            permanent: true,
          );
        }
        if (!Get.isRegistered<HistoryService>()) {
          Get.put<HistoryService>(HistoryService(Get.find()), permanent: true);
        }
        final store = Get.isRegistered<OfflineStore>()
            ? Get.find<OfflineStore>()
            : null;
        OfflineSyncService? syncService;
        if (store != null) {
          syncService = Get.isRegistered<OfflineSyncService>()
              ? Get.find<OfflineSyncService>()
              : Get.put<OfflineSyncService>(
                  OfflineSyncService(
                    entriesService: Get.find(),
                    historyService: Get.find(),
                    typesService: Get.find(),
                    store: store,
                  ),
                  permanent: true,
                );
        }
        String timezone() =>
            Get.find<AuthController>().user.value?.tz ?? 'Asia/Jakarta';
        double usdRate() => Get.find<AuthController>().user.value?.usdRate ?? 0;
        final entriesRepository = EntriesRepository(
          entriesService: Get.find(),
          historyService: Get.find(),
          offlineStore: store,
          syncService: syncService,
          timezone: timezone,
          usdRate: usdRate,
        );
        final typesRepository = TypesRepository(
          typesService: Get.find(),
          offlineStore: store,
          syncService: syncService,
        );
        Get.put<ShellController>(ShellController());
        Get.put<DashboardController>(DashboardController(Get.find()));
        Get.put<CalendarController>(CalendarController(Get.find()));
        Get.put<EntriesController>(
          EntriesController(
            Get.find(),
            Get.find(),
            Get.find(),
            repository: entriesRepository,
            typesRepository: typesRepository,
          ),
        );
        Get.put<EntryActionsController>(
          EntryActionsController(
            Get.find(),
            Get.find(),
            Get.find(),
            Get.find(),
          ),
        );
        Get.put<TypesController>(
          TypesController(Get.find(), repository: typesRepository),
        );
        Get.put<HomeController>(
          HomeController(
            Get.find(),
            offlineStore: Get.isRegistered<OfflineStore>()
                ? Get.find<OfflineStore>()
                : null,
          ),
        );
        Get.put<NotificationsController>(NotificationsController(Get.find()));
      }),
    ),
  ];
}
