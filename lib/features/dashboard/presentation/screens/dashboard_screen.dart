import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/sync/connectivity_monitor.dart';
import '../../../../features/citizen/presentation/screens/citizen_list_view.dart';
import '../../../../features/map/screens/ward_map_tab.dart';
import '../../../../features/shell/profile_tab.dart';
import '../../../../features/shell/services_tab.dart';
import '../../../../shared/widgets/app_bottom_nav_bar.dart';
import '../views/offline_dashboard_view.dart';
import '../views/online_dashboard_view.dart';

/// Host screen for the main app shell.
///
/// Owns the bottom-navigation state and renders the matching tab. The first
/// (Dashboard) tab switches between the connected [OnlineDashboardView] and the
/// field [OfflineDashboardView] based on the [ConnectivityMonitor] stream.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.connectivityMonitor});

  /// Injectable for tests; defaults to the shared singleton.
  final ConnectivityMonitor? connectivityMonitor;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  static const List<AppNavItem> _navItems = [
    AppNavItem(iconAsset: AppAssets.navDashboard, label: 'Dashboard'),
    AppNavItem(iconAsset: AppAssets.navCitizen, label: 'Citizen'),
    AppNavItem(iconAsset: AppAssets.navMap, label: 'Map'),
    AppNavItem(iconAsset: AppAssets.navServices, label: 'Services'),
    AppNavItem(iconAsset: AppAssets.navProfile, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _DashboardTab(
            connectivityMonitor:
                widget.connectivityMonitor ?? ConnectivityMonitor.instance,
          ),
          const CitizenListView(),
          const WardMapTab(),
          const ServicesTab(),
          const ProfileTab(),
        ],
      ),
      bottomNavigationBar: AppBottomNavBar(
        items: _navItems,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}

/// Dashboard tab: resolves online vs. offline content from connectivity.
class _DashboardTab extends StatelessWidget {
  const _DashboardTab({required this.connectivityMonitor});

  final ConnectivityMonitor connectivityMonitor;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: connectivityMonitor.changes,
      initialData: connectivityMonitor.isOnline,
      builder: (context, snapshot) {
        final bool isOnline = snapshot.data ?? false;
        return isOnline
            ? const OnlineDashboardView()
            : const OfflineDashboardView();
      },
    );
  }
}

