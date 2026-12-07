import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../services/demo_data_service.dart';
import '../services/storage_service.dart';
import 'backup_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'supermarkets_screen.dart';

class HomeShell extends StatefulWidget {
  final StorageService storageService;
  final ValueNotifier<ThemeMode> themeNotifier;

  const HomeShell({
    super.key,
    required this.storageService,
    required this.themeNotifier,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  final GlobalKey<DashboardScreenState> _dashboardKey = GlobalKey<DashboardScreenState>();
  final GlobalKey<SupermarketsScreenState> _supermarketsKey = GlobalKey<SupermarketsScreenState>();

  void _refreshAll() {
    _dashboardKey.currentState?.reloadData();
    _supermarketsKey.currentState?.reloadData();
  }

  Future<void> _resetDemoData() async {
    await DemoDataService.applyDemoData(widget.storageService);
    _refreshAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تمت إعادة ضبط البيانات التجريبية بنجاح')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        key: _dashboardKey,
        storageService: widget.storageService,
        onRequestAddSupermarket: () => setState(() => _currentIndex = 1),
      ),
      SupermarketsScreen(
        key: _supermarketsKey,
        storageService: widget.storageService,
        onUpdated: _refreshAll,
      ),
      BackupScreen(
        storageService: widget.storageService,
        onDataRestored: _refreshAll,
      ),
      SettingsScreen(
        storageService: widget.storageService,
        themeNotifier: widget.themeNotifier,
        isTab: true,
        onSettingsUpdated: _refreshAll,
      ),
    ];

    return Scaffold(
      body: Column(
        children: [
          if (AppConfig.isDemoMode)
            Material(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.science_outlined,
                        size: 18,
                        color: Theme.of(context).colorScheme.onTertiaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'نسخة تجريبية (Demo) — بيانات افتراضية للعرض فقط',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onTertiaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _resetDemoData,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.restart_alt_rounded, size: 16),
                        label: const Text('إعادة ضبط'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: pages,
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          _refreshAll();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics_rounded),
            label: 'التحليلات',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'السوبرات',
          ),
          NavigationDestination(
            icon: Icon(Icons.cloud_sync_outlined),
            selectedIcon: Icon(Icons.cloud_sync_rounded),
            label: 'النسخ المشفر',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }
}
