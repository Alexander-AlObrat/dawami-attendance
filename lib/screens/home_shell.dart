import 'package:flutter/material.dart';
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
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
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
