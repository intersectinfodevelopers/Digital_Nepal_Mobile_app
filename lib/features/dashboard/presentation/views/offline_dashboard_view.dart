import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/router/app_router.dart';
import '../../../../shared/widgets/connectivity_banner.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../widgets/stat_card.dart';

/// Field dashboard shown while the device is offline.
class OfflineDashboardView extends StatelessWidget {
  const OfflineDashboardView({super.key});

  static const List<
      ({String name, String nid, String type, String time, WorkStatus status})>
      _activity = [
    (
      name: 'Hari Thapa',
      nid: 'NID: 12***-6****-8****',
      type: 'Registration',
      time: '10:22 AM',
      status: WorkStatus.pending,
    ),
    (
      name: 'Sita Maya Gurung',
      nid: 'NID: 43***-6****-2****',
      type: 'Disability Assessement',
      time: '12:08 AM',
      status: WorkStatus.approved,
    ),
    (
      name: 'Ratna Karki',
      nid: 'NID: 23***-3****-1****',
      type: 'Registration',
      time: '01:22 PM',
      status: WorkStatus.rejected,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ConnectivityBanner(isOnline: false),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              // Ward identity.
              const Text(
                'Ward 03',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Kummayak Rural Municipality, Panchthar',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: const [
                  Icon(Icons.history, size: 16, color: AppColors.textMuted),
                  SizedBox(width: 6),
                  Text(
                    'Last synced: Today, 10:42AM',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Primary actions.
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Builder(
                  builder: (context) => ElevatedButton.icon(
                  onPressed: () => Navigator.of(context)
                      .pushNamed(AppRouter.registerCitizenRoute),
                  icon: const Icon(Icons.person_add_alt_1, size: 20),
                  label: const Text(
                    'Register Citizen',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _OutlinedAction(
                      icon: Icons.list_alt_outlined,
                      label: 'View Queue',
                      color: AppColors.navy,
                      onPressed: () {},
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _OutlinedAction(
                      icon: Icons.sync,
                      label: 'Force sync',
                      color: AppColors.danger,
                      onPressed: () {},
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Metrics.
              const StatCard(
                label: 'Registrations Today',
                value: '12',
                valueColor: AppColors.navy,
              ),
              const SizedBox(height: 12),
              Row(
                children: const [
                  Expanded(
                    child: StatCard(
                      label: 'Pending Sync',
                      value: '3',
                      valueColor: AppColors.warning,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      label: 'Offline Records',
                      value: '5',
                      valueColor: AppColors.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              const _SearchBox(),
              const SizedBox(height: 24),

              const Text(
                'RECENT ACTIVITY',
                style: TextStyle(
                  color: AppColors.textDark,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 12),
              for (final item in _activity) ...[
                _ActivityCard(
                  name: item.name,
                  nid: item.nid,
                  type: item.type,
                  time: item.time,
                  status: item.status,
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _OutlinedAction extends StatelessWidget {
  const _OutlinedAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SEARCH CITIZEN',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            decoration: InputDecoration(
              hintText: 'Name, NID, or Phone...',
              hintStyle:
                  const TextStyle(color: AppColors.textMuted, fontSize: 14),
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              suffixIcon:
                  const Icon(Icons.search, color: AppColors.danger, size: 22),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.name,
    required this.nid,
    required this.type,
    required this.time,
    required this.status,
  });

  final String name;
  final String nid;
  final String type;
  final String time;
  final WorkStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: AppColors.navy),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  color: AppColors.textDark,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                nid,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusChip(status: status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          type,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          time,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
