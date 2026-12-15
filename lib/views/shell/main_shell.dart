import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/entries_controller.dart';
import '../../models/enums.dart';
import '../../utils/date_helper.dart';
import '../entries/entries_page.dart';
import '../entries/entry_form_sheet.dart';
import '../home/home_page.dart';
import '../types/types_page.dart';
import '../widgets/amount_text.dart';
import '../widgets/state_view.dart';

import '../widgets/type_icon.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  Future<void> _createEntry() async {
    await showEntryFormSheet(
      context,
      controller: Get.find<EntriesController>(),
    );
  }

  void _select(int index) => setState(() => _selectedIndex = index);

  @override
  Widget build(BuildContext context) {
    final pages = [
      _DashboardTab(onOpenSchedules: () => _select(1)),
      const EntriesPage(),
      const TypesPage(),
      const HomePage(),
    ];
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      floatingActionButton: FloatingActionButton(
        onPressed: _createEntry,
        tooltip: 'Tambah jadwal',
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 7,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.space_dashboard_outlined,
                label: 'Beranda',
                selected: _selectedIndex == 0,
                onTap: () => _select(0),
              ),
              _NavItem(
                icon: Icons.receipt_long_outlined,
                label: 'Jadwal',
                selected: _selectedIndex == 1,
                onTap: () => _select(1),
              ),
              const SizedBox(width: 64),
              _NavItem(
                icon: Icons.widgets_outlined,
                label: 'Tipe',
                selected: _selectedIndex == 2,
                onTap: () => _select(2),
              ),
              _NavItem(
                icon: Icons.settings_outlined,
                label: 'Pengaturan',
                selected: _selectedIndex == 3,
                onTap: () => _select(3),
              ),
            ],
          ),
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
    final color = selected
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: entries.load,
        child: Obx(() {
          final name = auth.user.value?.nickname?.isNotEmpty == true
              ? auth.user.value!.nickname!
              : auth.user.value?.name ?? 'di Schemon';
          final items = entries.entries.take(5).toList();
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: AppColors.brandGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.event_note_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Schemon',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: entries.load,
                    tooltip: 'Perbarui',
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                greeting(),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                name,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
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
                          color: Theme.of(context).colorScheme.primary
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.event_available_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${entries.total} jadwal aktif',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pantau tagihan, langganan, cicilan, dan pemasukan.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Jadwal terdekat',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenSchedules,
                    child: const Text('Lihat semua'),
                  ),
                ],
              ),
              if (entries.isLoading.value && items.isEmpty)
                SizedBox(height: 160, child: StateView.loading())
              else if (entries.errorMessage.value != null && items.isEmpty)
                SizedBox(
                  height: 200,
                  child: StateView.error(
                    entries.errorMessage.value!,
                    onRetry: entries.load,
                  ),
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
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 8),
                        const Text('Mulai dari satu jadwal'),
                        const SizedBox(height: 4),
                        Text(
                          'Tekan tombol + untuk mencatat jadwal pertamamu.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final entry in items)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: TypeIcon.fromSummary(entry.type, size: 42),
                      title: Text(
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${entry.type.name} / ${formatShortDate(entry.dueDate)}',
                      ),
                      trailing: entry.mode == EntryMode.open
                          ? const Text('Terbuka')
                          : AmountText(
                              amount: entry.amount,
                              currency: entry.currency,
                              direction: entry.direction,
                              signed: false,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                    ),
                  ),
            ],
          );
        }),
      ),
    );
  }
}
