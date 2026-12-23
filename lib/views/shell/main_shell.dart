/// Shell utama: header global, konten tab, dan bottom nav dengan FAB di
/// tengah bar sesuai prototipe (tanpa notch).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/calendar_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/entries_controller.dart';
import '../../controllers/home_controller.dart';
import '../../controllers/notifications_controller.dart';
import '../../controllers/shell_controller.dart';
import '../../controllers/types_controller.dart';
import '../../services/connectivity_state.dart';
import '../dashboard/dashboard_page.dart';
import '../entries/entries_page.dart';
import '../entries/entry_form_sheet.dart';
import '../home/home_page.dart';
import '../notifications/notification_sheet.dart';
import '../types/types_page.dart';
import '../widgets/app_header.dart';
import '../widgets/offline_banner.dart';
import '../widgets/pressable.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  bool _refreshing = false;
  late final ShellController _shell = Get.find<ShellController>();
  late final ConnectivityState _connectivity = Get.find<ConnectivityState>();
  late final Worker _tabWorker;
  late final Worker _connectivityWorker;
  Timer? _offlineRetryTimer;
  late final EntriesController _entries = Get.find<EntriesController>();
  late final TypesController _types = Get.find<TypesController>();
  late final DashboardController _dashboard = Get.find<DashboardController>();
  late final CalendarController _calendar = Get.find<CalendarController>();
  late final NotificationsController _notifications =
      Get.find<NotificationsController>();
  late final List<Widget> _pages = [
    DashboardPage(onOpenSchedules: _openSchedules),
    const EntriesPage(),
    const TypesPage(),
    const HomePage(),
  ];

  @override
  void initState() {
    super.initState();
    // Tab juga bisa dipindah dari luar (mis. deep-link notifikasi).
    _tabWorker = ever<int>(_shell.tabIndex, (index) {
      if (index != _selectedIndex && mounted) {
        setState(() => _selectedIndex = index);
      }
    });
    WidgetsBinding.instance.addObserver(this);
    _connectivityWorker = ever<bool>(_connectivity.isOffline, (offline) {
      if (offline) {
        _scheduleOfflineRetry();
      } else {
        _stopOfflineRetry();
      }
    });
    if (_connectivity.isOffline.value) _scheduleOfflineRetry();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Kembali ke aplikasi saat offline: langsung coba sinkron ulang.
    if (state == AppLifecycleState.resumed &&
        _connectivity.isOffline.value &&
        !_refreshing) {
      unawaited(_refreshActive());
    }
  }

  void _scheduleOfflineRetry() {
    if (_offlineRetryTimer != null) return;
    _offlineRetryTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      if (!_connectivity.isOffline.value) {
        _stopOfflineRetry();
        return;
      }
      if (!_refreshing) unawaited(_refreshActive());
    });
  }

  void _stopOfflineRetry() {
    _offlineRetryTimer?.cancel();
    _offlineRetryTimer = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopOfflineRetry();
    _connectivityWorker.dispose();
    _tabWorker.dispose();
    super.dispose();
  }

  Future<void> _createEntry() async {
    await showEntryFormSheet(context, controller: _entries);
  }

  void _select(int index) {
    if (_selectedIndex != index) setState(() => _selectedIndex = index);
    _shell.selectTab(index);
  }

  /// Buka tab Jadwal dengan filter preset dari pintasan statistik Beranda.
  void _openSchedules(String status, String direction) {
    _entries.applyFilterPreset(status: status, direction: direction);
    _select(1);
  }

  /// Tombol perbarui di header memuat ulang tab aktif beserta kalender dan
  /// antrian pengingat; ikon tombol berputar selama proses.
  Future<void> _refreshActive() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final home = Get.find<HomeController>();
      switch (_selectedIndex) {
        case 0:
          await Future.wait([
            _dashboard.load(),
            _calendar.load(force: true),
            _notifications.load(),
          ]);
        case 1:
          await Future.wait([_entries.load(), _notifications.load()]);
        case 2:
          await Future.wait([_types.load(), _notifications.load()]);
        case 3:
          await Future.wait([home.load(), _notifications.load()]);
        default:
          break;
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    _shell.hostContext = context;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Obx(
              () => AppHeader(
                onRefresh: _refreshActive,
                refreshing: _refreshing,
                onNotifications: () => showNotificationSheet(
                  context,
                  onOpenOverdue: () => _openSchedules('overdue', 'all'),
                ),
                badgeCount: _notifications.unreadCount.value,
              ),
            ),
            OfflineBanner(
              connectivity: _connectivity,
              onRetry: _refreshActive,
              retrying: _refreshing,
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  // TickerMode mematikan animasi tab yang tidak terlihat
                  // (mis. titik berdenyut status Terlambat) agar tidak
                  // memproses frame percuma.
                  for (var i = 0; i < _pages.length; i++)
                    TickerMode(enabled: i == _selectedIndex, child: _pages[i]),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _BottomBar(
        selectedIndex: _selectedIndex,
        onSelect: _select,
        onFab: _createEntry,
      ),
    );
  }
}

/// Bottom nav ala prototipe: bar polos 66px dengan FAB 52px tepat di tengah,
/// indikator batang di atas tab aktif.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.selectedIndex,
    required this.onSelect,
    required this.onFab,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onFab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.line)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewPadding.bottom,
      ),
      child: SizedBox(
        height: 66,
        child: Stack(
          children: [
            Row(
              children: [
                _NavItem(
                  icon: Icons.dashboard_outlined,
                  label: 'Beranda',
                  selected: selectedIndex == 0,
                  onTap: () => onSelect(0),
                ),
                _NavItem(
                  icon: Icons.receipt_long,
                  label: 'Jadwal',
                  selected: selectedIndex == 1,
                  onTap: () => onSelect(1),
                ),
                // Slot tengah kosong untuk FAB.
                const Spacer(),
                _NavItem(
                  icon: Icons.widgets_outlined,
                  label: 'Tipe',
                  selected: selectedIndex == 2,
                  onTap: () => onSelect(2),
                ),
                _NavItem(
                  icon: Icons.settings_outlined,
                  label: 'Pengaturan',
                  selected: selectedIndex == 3,
                  onTap: () => onSelect(3),
                ),
              ],
            ),
            Positioned(
              top: 7,
              left: 0,
              right: 0,
              child: Center(
                child: Semantics(
                  button: true,
                  label: 'Tambah jadwal',
                  child: Tooltip(
                    message: 'Tambah jadwal',
                    child: Material(
                      color: palette.primary,
                      shape: const CircleBorder(),
                      shadowColor: palette.primary.withValues(alpha: 0.3),
                      elevation: 6,
                      child: InkWell(
                        onTap: onFab,
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: Icon(
                            Icons.add,
                            size: 26,
                            color: theme.brightness == Brightness.dark
                                ? palette.base
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final color = selected ? palette.primary : palette.sub;

    return Expanded(
      child: Pressable(
        scale: 0.94,
        opacity: 1,
        onTap: onTap,
        child: SizedBox(
          height: 66,
          child: Stack(
            children: [
              // Indikator batang di tepi atas bar saat tab aktif.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: selected ? 1 : 0,
                    child: Container(
                      width: 26,
                      height: 3,
                      decoration: BoxDecoration(
                        color: palette.primary,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: color, size: 22),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 11,
                        color: color,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
