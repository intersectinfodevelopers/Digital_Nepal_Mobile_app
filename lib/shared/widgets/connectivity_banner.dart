import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../core/sync/connectivity_monitor.dart';

/// Full-width status strip shown at the top of field screens.
///
/// Reused on both the dashboard and the registration wizard. It is
/// connectivity-aware so the *same* widget serves the offline build today and
/// the online build later: pass [isOnline] and it picks the right colour and
/// copy. When [isOnline] is true it collapses to a slim green "synced" bar; when
/// offline it shows the crimson "changes will sync automatically" notice.
class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({super.key, required this.isOnline});

  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    final Color color = isOnline ? AppColors.success : AppColors.danger;
    final IconData icon =
        isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded;
    final String message = isOnline
        ? 'Online - All changes are synced'
        : 'Offline Mode - Changes will sync automatically';

    return Container(
      width: double.infinity,
      color: color,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.white, size: 18),
              const SizedBox(width: 10),
              Text(
                message,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [ConnectivityBanner] driven by the real [ConnectivityMonitor] — drop it at
/// the top of any screen and it tracks online/offline live.
class LiveConnectivityBanner extends StatelessWidget {
  const LiveConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: ConnectivityMonitor.instance.changes,
      initialData: ConnectivityMonitor.instance.isOnline,
      builder: (context, snapshot) =>
          ConnectivityBanner(isOnline: snapshot.data ?? false),
    );
  }
}
