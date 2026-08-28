import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../shared/widgets/connectivity_banner.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../data/datasources/citizen_local_datasource.dart';
import 'citizen_detail_screen.dart';

/// Citizen tab — all registered citizens as tappable info cards.
///
/// Reads the on-device database, so the list is identical online and offline;
/// only each record's sync chip differs. Tapping a card opens the full
/// [CitizenDetailScreen]. Live-search by name or citizenship number.
class CitizenListView extends StatefulWidget {
  const CitizenListView({super.key});

  @override
  State<CitizenListView> createState() => _CitizenListViewState();
}

class _CitizenListViewState extends State<CitizenListView> {
  final CitizenLocalDatasource _local = CitizenLocalDatasource();
  final TextEditingController _search = TextEditingController();

  List<LocalCitizenRecord> _records = const [];

  /// null = all; otherwise a record sync_status value (§8, lowercase).
  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    SyncEngine.instance.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    SyncEngine.instance.removeListener(_reload);
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final records = await _local.searchRecords(
        query: _search.text, syncStatus: _statusFilter);
    if (!mounted) return;
    setState(() => _records = records);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const LiveConnectivityBanner(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Citizens',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _search,
                onChanged: (_) => _reload(),
                decoration: InputDecoration(
                  hintText: 'Search by name or citizenship no...',
                  hintStyle: const TextStyle(
                      color: AppColors.textMuted, fontSize: 14),
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.white,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  suffixIcon: const Icon(Icons.search,
                      color: AppColors.navy, size: 22),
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
                    borderSide:
                        const BorderSide(color: AppColors.navy, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (label, value) in const [
                      ('All', null),
                      ('Pending', 'pending'),
                      ('Synced', 'synced'),
                      ('Conflict', 'conflict'),
                      ('Failed', 'failed'),
                    ]) ...[
                      ChoiceChip(
                        label: Text(label),
                        selected: _statusFilter == value,
                        selectedColor: AppColors.navy.withValues(alpha: 0.12),
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _statusFilter == value
                              ? AppColors.navy
                              : AppColors.textMuted,
                        ),
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) {
                          setState(() => _statusFilter = value);
                          _reload();
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _records.isEmpty
              ? Center(
                  child: Text(
                    _search.text.trim().isEmpty
                        ? 'No citizens registered yet.'
                        : 'No citizens match "${_search.text.trim()}".',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 14),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: _records.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => CitizenInfoCard(
                      record: _records[index],
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CitizenDetailScreen(
                                record: _records[index]),
                          ),
                        );
                        _reload();
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// Citizen summary card: white surface with a thin navy border. Tapping opens
/// the full record.
class CitizenInfoCard extends StatelessWidget {
  const CitizenInfoCard({super.key, required this.record, required this.onTap});

  final LocalCitizenRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.borderDark, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person_outline,
                    color: AppColors.navy, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.nameEn,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Citizenship: ${record.citizenshipNoNorm}',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                status: switch (record.syncStatus) {
                  'synced' => WorkStatus.approved,
                  'failed' || 'conflict' => WorkStatus.rejected,
                  _ => WorkStatus.pending,
                },
                labelOverride: switch (record.syncStatus) {
                  'synced' => 'Synced',
                  'failed' => 'Failed',
                  'conflict' => 'Conflict',
                  _ => 'Pending',
                },
              ),
              const Icon(Icons.chevron_right,
                  color: AppColors.textMuted, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
