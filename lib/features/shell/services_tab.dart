import 'package:flutter/material.dart';

import '../../app/router/app_router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/enums.dart';
import '../../core/di/injection.dart';
import '../../core/session/session_manager.dart';
import '../../core/sync/sync_engine.dart';
import '../citizen/data/datasources/citizen_local_datasource.dart';
import '../analytics/screens/ward_analytics_screen.dart';
import '../approvals/screens/approvals_screen.dart';
import '../benefits/screens/benefits_screen.dart';
import '../conflicts/screens/conflicts_screen.dart';
import '../grievance/screens/grievances_screen.dart';
import '../idcard/screens/id_cards_screen.dart';
import '../map/data/map_local_datasource.dart';
import '../../data/models/user_account.dart';

/// Services tab — the role-gated feature menu (§11).
///
/// WARD_ADMIN: Register, ID Cards, Grievances, Sync.
/// LOCAL_BODY_ADMIN: Approvals, Conflicts, Benefits, ID Cards, Grievances,
/// Sync. Pending/conflict counts badge the Sync entry.
class ServicesTab extends StatefulWidget {
  const ServicesTab({super.key});

  @override
  State<ServicesTab> createState() => _ServicesTabState();
}

class _ServicesTabState extends State<ServicesTab> {
  final CitizenLocalDatasource _local = CitizenLocalDatasource();
  LocalQueueStats? _stats;

  @override
  void initState() {
    super.initState();
    SyncEngine.instance.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    SyncEngine.instance.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final stats = await _local.stats();
    if (mounted) setState(() => _stats = stats);
  }

  @override
  Widget build(BuildContext context) {
    final user = getIt<SessionManager>().currentUser;
    final role = user?.role;
    final isWard = role == UserRole.wardAdmin;
    final isLocalBody = role == UserRole.localBodyAdmin;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Text(
            'Services',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 8),
              child: Text(
                '${user.role.label} · ${user.fullName}',
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ),
          const SizedBox(height: 8),
          if (isWard)
            _ServiceTile(
              icon: Icons.person_add_alt_outlined,
              title: 'Register Citizen',
              subtitle: 'Full census wizard — works offline',
              onTap: () => Navigator.of(context)
                  .pushNamed(AppRouter.registerCitizenRoute)
                  .then((_) => _reload()),
            ),
          _ServiceTile(
            icon: Icons.insights_outlined,
            title: 'Ward Analytics',
            subtitle: isLocalBody
                ? 'Full data breakdown for any ward'
                : 'Full data breakdown for your ward',
            onTap: () => _openAnalytics(context, user),
          ),
          if (isLocalBody) ...[
            _ServiceTile(
              icon: Icons.fact_check_outlined,
              title: 'Edit Approvals',
              subtitle: 'Review proposed citizen edits',
              onTap: () => _push(const ApprovalsScreen()),
            ),
            _ServiceTile(
              icon: Icons.call_merge_outlined,
              title: 'Sync Conflicts',
              subtitle: 'Server vs device — resolve version conflicts',
              badgeCount: _stats?.conflicts ?? 0,
              onTap: () => _push(const ConflictsScreen()),
            ),
            _ServiceTile(
              icon: Icons.payments_outlined,
              title: 'Benefits',
              subtitle: 'Disbursement register',
              onTap: () => _push(const BenefitsScreen()),
            ),
          ],
          _ServiceTile(
            icon: Icons.badge_outlined,
            title: 'ID Cards',
            subtitle: isLocalBody
                ? 'Approve, reject, revoke'
                : 'Track and hand over cards',
            onTap: () => _push(const IdCardsScreen()),
          ),
          _ServiceTile(
            icon: Icons.forum_outlined,
            title: 'Grievances',
            subtitle: 'File, track, and reopen grievances',
            onTap: () => _push(const GrievancesScreen()),
          ),
          _ServiceTile(
            icon: Icons.sync_outlined,
            title: 'Sync Queue',
            subtitle: 'Pending offline registrations',
            badgeCount: _stats?.pendingSync ?? 0,
            onTap: () => Navigator.of(context)
                .pushNamed(AppRouter.syncQueueRoute)
                .then((_) => _reload()),
          ),
        ],
      ),
    );
  }

  void _push(Widget screen) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen))
        .then((_) => _reload());
  }

  /// Ward Admins go straight to their own ward; Local Body Admins pick one
  /// from the full ward list first (they don't have a single wardId).
  Future<void> _openAnalytics(BuildContext context, UserAccount? user) async {
    String? wardId = user?.wardId;
    if (wardId == null) {
      final wards = await MapLocalDatasource().wardNumbers();
      if (!context.mounted) return;
      final sorted = wards.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      wardId = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'Select a ward',
                    style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800),
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final entry in sorted)
                        ListTile(
                          leading: const Icon(Icons.insights_outlined,
                              color: AppColors.navy),
                          title: Text('Ward ${entry.value}'),
                          onTap: () =>
                              Navigator.of(context).pop(entry.key),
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
    if (wardId == null || !context.mounted) return;
    _push(WardAnalyticsScreen(wardId: wardId));
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.navy.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.navy, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textDark,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                if (badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.crimson,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const Icon(Icons.chevron_right,
                    color: AppColors.textMuted, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
