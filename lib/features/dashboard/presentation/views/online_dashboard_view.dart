import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/session/session_manager.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../data/datasources/local/reference_data_service.dart';
import '../../../../features/citizen/data/datasources/citizen_local_datasource.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../widgets/section_header.dart';
import '../widgets/stat_card.dart';

/// Connected dashboard for a municipality office.
///
/// Census collection is available online too (doc §7.2 step 9: online branch
/// POSTs directly to the server) — the same Register Citizen wizard is
/// launched from here; only the submission path differs.
class OnlineDashboardView extends StatefulWidget {
  const OnlineDashboardView({super.key});

  @override
  State<OnlineDashboardView> createState() => _OnlineDashboardViewState();
}

class _OnlineDashboardViewState extends State<OnlineDashboardView> {
  static const List<({String title, String subtitle})> _approvals = [
    (title: 'Citizen Registration', subtitle: 'Ward 18  •  Application #412'),
    (title: 'Disability Assessement', subtitle: 'Ward 08  •  Application #823'),
  ];

  static const List<({String name, String type, String time})> _idRequests = [
    (name: 'Ram Sharma', type: 'New ID Card', time: 'Submitted 3 hours ago'),
    (name: 'Purna Gurung', type: 'Edit ID Card', time: 'Submitted 7 hours ago'),
  ];

  final CitizenLocalDatasource _local = CitizenLocalDatasource();
  final ReferenceDataService _reference = ReferenceDataService();
  LocalQueueStats _stats = const LocalQueueStats(
    registrationsToday: 0,
    pendingSync: 0,
    totalRecords: 0,
  );

  /// Who is actually signed in and where — "Ward 1 Officer" of
  /// "Kathmandu Metropolitan City", not a static design-mock label.
  String _identityTitle = '';
  String _identitySubtitle = '';

  @override
  void initState() {
    super.initState();
    SyncEngine.instance.addListener(_reload);
    _reload();
    _loadIdentity();
  }

  @override
  void dispose() {
    SyncEngine.instance.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final stats = await _local.stats();
    if (!mounted) return;
    setState(() => _stats = stats);
  }

  Future<void> _loadIdentity() async {
    final user = getIt<SessionManager>().currentUser;
    if (user == null) return;
    final municipality = await _reference.municipalityName(user.municipalityId);
    final wardNo = await _reference.wardNumber(user.wardId);
    if (!mounted) return;
    setState(() {
      _identityTitle = switch (user.role) {
        UserRole.wardAdmin =>
          wardNo != null ? 'Ward $wardNo Officer' : 'Ward Officer',
        UserRole.localBodyAdmin => 'Local Body Admin',
        _ => user.role.label,
      };
      _identitySubtitle = municipality ?? '';
    });
  }

  Future<void> _syncNow() async {
    final result = await SyncEngine.instance.syncNow();
    if (!mounted) return;
    final message = result == null
        ? 'Nothing to sync.'
        : result.hasFailures
            ? 'Sync failed — records kept for retry.'
            : '${result.succeeded} record(s) synced.';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _OfficeHeader(title: _identityTitle, subtitle: _identitySubtitle),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              // Census collection — same wizard as offline; submits directly
              // to the server while connected.
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context)
                        .pushNamed(AppRouter.registerCitizenRoute);
                    _reload();
                  },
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
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      label: 'Registered Today',
                      value: '${_stats.registrationsToday}',
                      valueColor: AppColors.navy,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        await Navigator.of(context)
                            .pushNamed(AppRouter.syncQueueRoute);
                        _reload();
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: StatCard(
                        label: 'Pending Sync',
                        value: '${_stats.pendingSync}',
                        valueColor: _stats.pendingSync > 0
                            ? AppColors.warning
                            : AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Online-only: manual sync of any records queued while offline.
              ListenableBuilder(
                listenable: SyncEngine.instance,
                builder: (context, _) {
                  final bool syncing =
                      SyncEngine.instance.status == SyncStatus.syncing;
                  return SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: syncing ? null : _syncNow,
                      icon: const Icon(Icons.sync, size: 18),
                      label: Text(
                        syncing ? 'Syncing…' : 'Sync Now',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        side: const BorderSide(color: AppColors.navy),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              // Office metrics (placeholder until office APIs are wired).
              const Row(
                children: [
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
                      label: 'ID Card Requests',
                      value: '7',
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

/// Identity banner: which ward officer, of which municipality, is signed in
/// — resolved from the session + seeded ward/municipality reference tables
/// (never a static placeholder), so it's unambiguous whose data this is.
class _OfficeHeader extends StatelessWidget {
  const _OfficeHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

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
            children: [
              const Icon(Icons.account_balance,
                  color: AppColors.navy, size: 34),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.isEmpty ? ' ' : title,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle.isEmpty ? ' ' : subtitle,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                      overflow: TextOverflow.ellipsis,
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
