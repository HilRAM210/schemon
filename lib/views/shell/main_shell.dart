/// Shell utama: header global, konten tab, dan bottom nav dengan FAB di
/// tengah bar sesuai prototipe (tanpa notch).
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/entries_controller.dart';
import '../../controllers/home_controller.dart';
import '../../controllers/notifications_controller.dart';
import '../../controllers/types_controller.dart';
import '../../utils/date_helper.dart';
import '../entries/entries_page.dart';
import '../entries/entry_detail_sheet.dart';
import '../entries/entry_form_sheet.dart';
import '../home/home_page.dart';
import '../notifications/notification_sheet.dart';
import '../types/types_page.dart';
import '../widgets/app_button.dart';
import '../widgets/app_content_width.dart';
import '../widgets/app_header.dart';
import '../widgets/entry_card.dart';
import '../widgets/pressable.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  late final EntriesController _entries = Get.find<EntriesController>();
  late final TypesController _types = Get.find<TypesController>();
  late final NotificationsController _notifications =
      Get.find<NotificationsController>();
  late final List<Widget> _pages = [
    _DashboardTab(onOpenSchedules: () => _select(1)),
    const EntriesPage(),
    const TypesPage(),
    const HomePage(),
  ];

  Future<void> _createEntry() async {
    await showEntryFormSheet(context, controller: _entries);
  }

  void _select(int index) => setState(() => _selectedIndex = index);

  /// Tombol perbarui di header memuat ulang tab yang sedang aktif.
  void _refreshActive() {
    switch (_selectedIndex) {
      case 0:
        _entries.loadDashboard();
      case 1:
        _entries.load();
      case 2:
        _types.load();
      case 3:
        Get.find<HomeController>().load();
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Obx(
              () => AppHeader(
                onRefresh: _refreshActive,
                onNotifications: () => showNotificationSheet(context),
                badgeCount: _notifications.unreadCount.value,
              ),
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

class _DashboardTab extends StatelessWidget {
  const _DashboardTab({required this.onOpenSchedules});

  final VoidCallback onOpenSchedules;

  @override
  Widget build(BuildContext context) {
    final entries = Get.find<EntriesController>();
    final auth = Get.find<AuthController>();
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: entries.loadDashboard,
        child: AppContentWidth(
          child: Obx(() {
            final user = auth.user.value;
            final name = (user?.nickname?.isNotEmpty ?? false)
                ? user!.nickname!
                : (user?.name ?? 'di Schemon');
            final items = entries.dashboardItems;
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Text(
                  '${greeting()}, $name',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatLongDate(DateTime.now()),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.event_available_outlined,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${entries.dashboardTotal.value} jadwal aktif',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Diurutkan dari yang paling dekat jatuh temponya.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SectionHeader(
                  title: 'Jadwal Terdekat',
                  actionLabel: 'Lihat semua',
                  onAction: onOpenSchedules,
                ),
                if (entries.isDashboardLoading.value && items.isEmpty)
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SkeletonEntryCard(),
                      SkeletonEntryCard(),
                      SkeletonEntryCard(),
                    ],
                  )
                else if (items.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          Icon(
                            Icons.event_note_outlined,
                            size: 38,
                            color: theme.colorScheme.outline,
                          ),
                          const SizedBox(height: 8),
                          const Text('Mulai dari satu jadwal'),
                          const SizedBox(height: 4),
                          Text(
                            'Catat tagihan, cicilan, atau gajimu. Schemon yang '
                            'akan mengingatkan.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            label: 'Tambah jadwal',
                            onPressed: () => showEntryFormSheet(
                              context,
                              controller: entries,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final (index, entry) in items.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: EntryCard(
                        entry: entry,
                        index: index,
                        flash: entries.flashEntryId.value == entry.id,
                        onTap: () => showEntryDetailSheet(
                          context,
                          controller: entries,
                          entry: entry,
                        ),
                      ),
                    ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
