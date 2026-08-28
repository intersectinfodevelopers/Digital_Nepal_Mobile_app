import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/sync/connectivity_monitor.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../shared/widgets/connectivity_banner.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../data/datasources/citizen_local_datasource.dart';

/// Sync queue — every locally stored registration with its sync status
/// (doc §6.6 ward sync health: pending/synced/failed per device) plus a
/// manual sync trigger.
class SyncQueueScreen extends StatefulWidget {
  const SyncQueueScreen({super.key});

  @override
  State<SyncQueueScreen> createState() => _SyncQueueScreenState();
}

class _SyncQueueScreenState extends State<SyncQueueScreen> {
  final CitizenLocalDatasource _local = CitizenLocalDatasource();

  List<LocalCitizenRecord> _records = const [];
  DateTime? _lastSyncedAt;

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
    final records = await _local.recentRecords(limit: 100);
    final lastSynced = await SyncEngine.instance.lastSyncedAt();
    if (!mounted) return;
    setState(() {
      _records = records;
      _lastSyncedAt = lastSynced;
    });
  }

  Future<void> _syncNow() async {
    final result = await SyncEngine.instance.syncNow();
    if (!mounted) return;
    final String message;
    if (result == null) {
      message = 'Nothing to sync.';
    } else if (result.hasFailures) {
      message =
          'Sync failed for ${result.failed} record(s) — will retry with the same batch.';
    } else {
      message = '${result.succeeded} record(s) synced successfully.';
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final bool syncing = SyncEngine.instance.status == SyncStatus.syncing;
    final int pending = _records
        .where((r) => r.syncStatus == 'pending' || r.syncStatus == 'failed')
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Sync Queue'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.navy,
        elevation: 0,
      ),
      body: Column(
        children: [
          const LiveConnectivityBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$pending pending • ${_records.length} total records',
                        style: const TextStyle(
                          color: AppColors.textDark,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _lastSyncedAt == null
                            ? 'Never synced'
                            : 'Last synced: '
                                '${TimeOfDay.fromDateTime(_lastSyncedAt!).format(context)}',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                // Sync is online-only: the button disables while offline and
                // re-enables live when the connection returns.
                StreamBuilder<bool>(
                  stream: ConnectivityMonitor.instance.changes,
                  initialData: ConnectivityMonitor.instance.isOnline,
                  builder: (context, snapshot) {
                    final bool online = snapshot.data ?? false;
                    return ElevatedButton.icon(
                      onPressed: (!online || syncing) ? null : _syncNow,
                      icon: syncing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync, size: 18),
                      label: Text(
                        syncing
                            ? 'Syncing…'
                            : online
                                ? 'Sync Now'
                                : 'Offline',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: _records.isEmpty
                ? const Center(
                    child: Text(
                      'No offline records yet.',
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 14),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _reload,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: _records.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _RecordTile(record: _records[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record});

  final LocalCitizenRecord record;

  WorkStatus get _chipStatus => switch (record.syncStatus) {
        'synced' => WorkStatus.approved,
        'failed' || 'conflict' => WorkStatus.rejected,
        _ => WorkStatus.pending,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.nameEn,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Citizenship: ${record.citizenshipNoNorm}',
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 12.5),
                ),
                if (record.lastError != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Retry ${record.retryCount}: ${record.lastError}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.danger, fontSize: 11.5),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          StatusChip(
            status: _chipStatus,
            showDot: true,
            labelOverride: switch (record.syncStatus) {
              'synced' => 'Synced',
              'failed' => 'Failed',
              'conflict' => 'Conflict',
              _ => 'Pending',
            },
          ),
        ],
      ),
    );
  }
}
