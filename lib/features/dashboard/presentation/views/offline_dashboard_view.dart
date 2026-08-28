import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/session/session_manager.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../data/datasources/local/reference_data_service.dart';
import '../../../../features/citizen/data/datasources/citizen_local_datasource.dart';
import '../../../../shared/widgets/connectivity_banner.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../widgets/stat_card.dart';

/// Field dashboard shown while the device is offline.
///
/// Stats and recent activity are live from the on-device database; the header
/// timestamp comes from the sync engine. Rebuilds whenever the engine reports
/// queue or status changes.
class OfflineDashboardView extends StatefulWidget {
  const OfflineDashboardView({super.key});

  @override
  State<OfflineDashboardView> createState() => _OfflineDashboardViewState();
}

class _OfflineDashboardViewState extends State<OfflineDashboardView> {
  final CitizenLocalDatasource _local = CitizenLocalDatasource();
  final ReferenceDataService _reference = ReferenceDataService();

  LocalQueueStats _stats = const LocalQueueStats(
    registrationsToday: 0,
    pendingSync: 0,
    totalRecords: 0,
  );
  List<LocalCitizenRecord> _recent = const [];
  DateTime? _lastSyncedAt;

  /// Who is actually signed in and where — resolved from the session, never
  /// a static design-mock placeholder.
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
    final recent = await _local.recentRecords(limit: 5);
    final lastSynced = await SyncEngine.instance.lastSyncedAt();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _recent = recent;
      _lastSyncedAt = lastSynced;
    });
  }

  Future<void> _loadIdentity() async {
    final user = getIt<SessionManager>().currentUser;
    if (user == null) return;
    final municipality = await _reference.municipalityName(user.municipalityId);
    final wardNo = await _reference.wardNumber(user.wardId);
    if (!mounted) return;
    setState(() {
      _identityTitle = switch (user.role) {
        UserRole.wardAdmin => wardNo != null ? 'Ward $wardNo' : 'Ward Office',
        UserRole.localBodyAdmin => 'Local Body Admin',
        _ => user.role.label,
      };
      _identitySubtitle = municipality ?? '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ConnectivityBanner(isOnline: false),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              children: [
                // Ward identity — who is signed in, whose ward this is.
                Text(
                  _identityTitle.isEmpty ? ' ' : _identityTitle,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _identitySubtitle.isEmpty ? ' ' : _identitySubtitle,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.history,
                        size: 16, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Text(
                      _lastSyncedAt == null
                          ? 'Not synced yet'
                          : 'Last synced: '
                              '${TimeOfDay.fromDateTime(_lastSyncedAt!).format(context)}',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Primary actions.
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
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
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
                // Sync actions live on the online dashboard — while offline,
                // records simply queue up here for review.
                SizedBox(
                  width: double.infinity,
                  child: _OutlinedAction(
                    icon: Icons.list_alt_outlined,
                    label: 'View Queue',
                    color: AppColors.navy,
                    onPressed: () async {
                      await Navigator.of(context)
                          .pushNamed(AppRouter.syncQueueRoute);
                      _reload();
                    },
                  ),
                ),
                const SizedBox(height: 20),

                // Metrics — live from the local database.
                StatCard(
                  label: 'Registrations Today',
                  value: '${_stats.registrationsToday}',
                  valueColor: AppColors.navy,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'Pending Sync',
                        value: '${_stats.pendingSync}',
                        valueColor: AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: 'Offline Records',
                        value: '${_stats.totalRecords}',
                        valueColor: AppColors.danger,
                      ),
                    ),
                  ],
                ),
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
                if (_recent.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        'No registrations yet — tap "Register Citizen" to begin.',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 13.5),
                      ),
                    ),
                  )
                else
                  for (final record in _recent) ...[
                    _ActivityCard(record: record),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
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
  final VoidCallback? onPressed;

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

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.record});

  final LocalCitizenRecord record;

  @override
  Widget build(BuildContext context) {
    final WorkStatus chip = switch (record.syncStatus) {
      'synced' => WorkStatus.approved,
      'failed' || 'conflict' => WorkStatus.rejected,
      _ => WorkStatus.pending,
    };
    final String label = switch (record.syncStatus) {
      'synced' => 'Synced',
      'failed' => 'Failed',
      'conflict' => 'Conflict',
      _ => 'Pending',
    };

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
                                record.nameEn,
                                style: const TextStyle(
                                  color: AppColors.textDark,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Citizenship: ${record.citizenshipNoNorm}',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusChip(
                          status: chip,
                          labelOverride: label,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Registration',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          TimeOfDay.fromDateTime(record.createdAt)
                              .format(context),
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
