import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/enums.dart';
import '../../../core/di/injection.dart';
import '../../../core/error/failures.dart';
import '../../../core/session/session_manager.dart';
import '../../../data/datasources/local/reference_data_service.dart';
import '../../../data/datasources/remote/remote_api.dart';
import '../../../data/models/ward_analytics.dart';
import '../../../shared/widgets/form_section_card.dart';
import '../../dashboard/presentation/widgets/stat_card.dart';
import '../../map/poi_style.dart';

/// Full data breakdown for one ward — "decision-makers gain insights into
/// the ward's overall situation" (population, employment, education,
/// disability, household infrastructure, benefits, ID cards, grievances)
/// plus a public-facility directory so officials who don't already know the
/// area can see where its hospitals, schools, and offices actually are.
class WardAnalyticsScreen extends StatefulWidget {
  const WardAnalyticsScreen({super.key, required this.wardId});

  final String wardId;

  @override
  State<WardAnalyticsScreen> createState() => _WardAnalyticsScreenState();
}

class _WardAnalyticsScreenState extends State<WardAnalyticsScreen> {
  RemoteApi get _api => getIt<RemoteApi>();

  WardAnalyticsModel? _data;
  String? _municipalityName;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getWardAnalytics(widget.wardId);
      final municipalityId =
          getIt<SessionManager>().currentUser?.municipalityId;
      final muni =
          await ReferenceDataService().municipalityName(municipalityId);
      if (!mounted) return;
      setState(() {
        _data = data;
        _municipalityName = muni;
        _loading = false;
      });
    } on AppFailure catch (f) {
      if (!mounted) return;
      setState(() {
        _error = f.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_data != null ? 'Ward ${_data!.wardNo} Analytics' : 'Ward Analytics'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.navy,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 14),
                    ),
                  ),
                )
              : _buildBody(_data!),
    );
  }

  Widget _buildBody(WardAnalyticsModel d) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (_municipalityName != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _municipalityName!,
              style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Registered Citizens',
                value: '${d.totalCitizens}',
                valueColor: AppColors.navy,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                label: 'Public Facilities',
                value: '${d.facilities.length}',
                valueColor: AppColors.navy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Disability Cases',
                value: '${d.disabilityCount}',
                valueColor: AppColors.crimson,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                label: 'Benefits Disbursed',
                value: 'Rs. ${d.totalDisbursedNpr.toStringAsFixed(0)}',
                valueColor: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _BreakdownSection(
          title: 'Population by Sex',
          breakdown: d.sexBreakdown,
          labelFor: _pretty,
        ),
        _BreakdownSection(
          title: 'Population by Age',
          breakdown: d.ageBandBreakdown,
          labelFor: (k) => '$k yrs',
        ),
        _BreakdownSection(
          title: 'Registration Sync Status',
          breakdown: d.syncStatusBreakdown,
          labelFor: (k) => RecordSyncStatus.fromValue(k).label,
          colorFor: (k) => switch (k) {
            'synced' => AppColors.success,
            'conflict' || 'failed' => AppColors.danger,
            _ => AppColors.warning,
          },
        ),
        _BreakdownSection(
          title: 'Employment',
          breakdown: d.employmentBreakdown,
          labelFor: _pretty,
        ),
        _BreakdownSection(
          title: 'Education Level',
          breakdown: d.educationBreakdown,
          labelFor: _pretty,
        ),
        _BreakdownSection(
          title: 'Disability Type',
          breakdown: d.disabilityTypeBreakdown,
          labelFor: _pretty,
          emptyText: 'No disability cases recorded for this ward.',
        ),
        _BreakdownSection(
          title: 'Housing Type',
          breakdown: d.houseTypeBreakdown,
          labelFor: _pretty,
        ),
        _BreakdownSection(
          title: 'Electricity Source',
          breakdown: d.electricityBreakdown,
          labelFor: _pretty,
        ),
        _BreakdownSection(
          title: 'Water Source',
          breakdown: d.waterSourceBreakdown,
          labelFor: _pretty,
        ),
        _BreakdownSection(
          title: 'Sanitation',
          breakdown: d.sanitationBreakdown,
          labelFor: _pretty,
        ),
        _BreakdownSection(
          title: 'Internet Access',
          breakdown: d.internetAccessBreakdown,
          labelFor: _pretty,
        ),
        _BreakdownSection(
          title: 'Benefit Eligibility (citizens)',
          breakdown: d.eligibleBenefitCounts,
          labelFor: (k) => BenefitType.fromValue(k).label,
        ),
        _BreakdownSection(
          title: 'ID Card Status',
          breakdown: d.idCardStatusBreakdown,
          labelFor: (k) => IdCardStatus.fromValue(k).label,
        ),
        _BreakdownSection(
          title: 'Grievance Status',
          breakdown: d.grievanceStatusBreakdown,
          labelFor: (k) => GrievanceStatus.fromValue(k).label,
        ),
        _FacilitiesSection(facilities: d.facilities),
      ],
    );
  }

  static String _pretty(String raw) => raw
      .toLowerCase()
      .split('_')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

/// One breakdown as a labelled, max-relative horizontal bar chart — each
/// category's bar length is proportional to the largest category, with the
/// exact count and share-of-total shown alongside.
class _BreakdownSection extends StatelessWidget {
  const _BreakdownSection({
    required this.title,
    required this.breakdown,
    required this.labelFor,
    this.colorFor,
    this.emptyText = 'No data captured yet.',
  });

  final String title;
  final Map<String, int> breakdown;
  final String Function(String key) labelFor;
  final Color Function(String key)? colorFor;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final entries = breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = breakdown.values.fold(0, (a, b) => a + b);
    final max = entries.isEmpty ? 1 : entries.first.value;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FormSectionCard(
        title: title,
        children: [
          if (entries.isEmpty)
            Text(
              emptyText,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            )
          else
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            labelFor(entry.key),
                            style: const TextStyle(
                              color: AppColors.textDark,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${entry.value}'
                          '${total > 0 ? '  ·  ${(entry.value * 100 / total).round()}%' : ''}',
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: entry.value / max,
                        minHeight: 8,
                        backgroundColor: AppColors.surface,
                        color: colorFor?.call(entry.key) ?? AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// The facility directory: what's in this ward and where — the point being
/// that an official reviewing analytics may not already know the area.
class _FacilitiesSection extends StatelessWidget {
  const _FacilitiesSection({required this.facilities});

  final List<WardFacility> facilities;

  @override
  Widget build(BuildContext context) {
    final byCategory = <String, List<WardFacility>>{};
    for (final facility in facilities) {
      byCategory.putIfAbsent(facility.category, () => []).add(facility);
    }
    final categories = byCategory.keys.toList()
      ..sort((a, b) => byCategory[b]!.length.compareTo(byCategory[a]!.length));

    return FormSectionCard(
      title: 'Public Facilities (${facilities.length})',
      children: [
        if (facilities.isEmpty)
          const Text(
            'No landmarks recorded for this ward yet.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          )
        else
          for (final categoryValue in categories) ...[
            Builder(builder: (context) {
              final category = PoiCategory.fromValue(categoryValue);
              final items = byCategory[categoryValue]!;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(poiCategoryIcon(category),
                            size: 16, color: poiCategoryColor(category)),
                        const SizedBox(width: 6),
                        Text(
                          '${category.label} (${items.length})',
                          style: const TextStyle(
                            color: AppColors.textDark,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final facility in items)
                      Padding(
                        padding: const EdgeInsets.only(left: 22, bottom: 3),
                        child: Text(
                          '${facility.name}'
                          '${facility.nameNp != null ? ' · ${facility.nameNp}' : ''}',
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 12.5),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ],
      ],
    );
  }
}
