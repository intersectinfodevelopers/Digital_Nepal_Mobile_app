import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../widgets/section_header.dart';
import '../widgets/stat_card.dart';

/// Connected dashboard for a municipality office.
class OnlineDashboardView extends StatelessWidget {
  const OnlineDashboardView({super.key});

  static const List<({String title, String subtitle})> _approvals = [
    (title: 'Citizen Registration', subtitle: 'Ward 18  •  Application #412'),
    (title: 'Disability Assessement', subtitle: 'Ward 08  •  Application #823'),
  ];

  static const List<({String name, String type, String time})> _idRequests = [
    (name: 'Ram Sharma', type: 'New ID Card', time: 'Submitted 3 hours ago'),
    (name: 'Purna Gurung', type: 'Edit ID Card', time: 'Submitted 7 hours ago'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _OfficeHeader(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              // Metrics grid.
              Row(
                children: const [
                  Expanded(
                    child: StatCard(
                      label: 'Pending Approvals',
                      value: '4',
                      valueColor: AppColors.warning,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      label: 'Syncing Alerts',
                      value: '12',
                      valueColor: AppColors.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: const [
                  Expanded(
                    child: StatCard(
                      label: 'ID Card Requests',
                      value: '7',
                      valueColor: AppColors.navy,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      label: 'Reporting Wards',
                      value: '2',
                      valueColor: AppColors.navy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Approval queue.
              SectionHeader(
                icon: Icons.assignment_turned_in_outlined,
                title: 'Approval Queue',
                onViewAll: () {},
              ),
              const SizedBox(height: 12),
              _CardList(
                children: [
                  for (final item in _approvals)
                    _ApprovalRow(title: item.title, subtitle: item.subtitle),
                ],
              ),
              const SizedBox(height: 28),

              // ID card requests.
              SectionHeader(
                icon: Icons.badge_outlined,
                title: 'ID Card Requests',
                onViewAll: () {},
              ),
              const SizedBox(height: 12),
              _CardList(
                children: [
                  for (final item in _idRequests)
                    _IdRequestRow(
                      name: item.name,
                      type: item.type,
                      time: item.time,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OfficeHeader extends StatelessWidget {
  const _OfficeHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Row(
            children: const [
              Icon(Icons.account_balance, color: AppColors.navy, size: 34),
              SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Municipality Office',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Kummayak Rural Municipality',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White rounded card wrapping rows separated by dividers.
class _CardList extends StatelessWidget {
  const _CardList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = [];
    for (int i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(const Divider(height: 1, color: AppColors.border));
      }
      rows.add(children[i]);
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: rows),
    );
  }
}

class _ApprovalRow extends StatelessWidget {
  const _ApprovalRow({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const StatusChip(status: WorkStatus.pending, showDot: true),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _IdRequestRow extends StatelessWidget {
  const _IdRequestRow({
    required this.name,
    required this.type,
    required this.time,
  });

  final String name;
  final String type;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_outline, color: AppColors.textMuted),
          ),
          const SizedBox(width: 12),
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
                  type,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '• $time',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: AppColors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text(
              'Review',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
