/// Aggregate statistics for one ward — the "Ward Analytics" feature.
///
/// Every breakdown is keyed by the raw wire-value string (e.g. `'MALE'`,
/// `'UNEMPLOYED'`, `'RCC'`) so the UI layer decides how to prettify it,
/// exactly like every other model in this app. A real backend would likely
/// compute this as a materialized rollup rather than live joins; the mock
/// does live SQL aggregates against the same on-device tables.
class WardAnalyticsModel {
  const WardAnalyticsModel({
    required this.wardId,
    required this.wardNo,
    required this.totalCitizens,
    this.sexBreakdown = const {},
    this.ageBandBreakdown = const {},
    this.syncStatusBreakdown = const {},
    this.employmentBreakdown = const {},
    this.educationBreakdown = const {},
    this.disabilityCount = 0,
    this.disabilityTypeBreakdown = const {},
    this.houseTypeBreakdown = const {},
    this.electricityBreakdown = const {},
    this.waterSourceBreakdown = const {},
    this.sanitationBreakdown = const {},
    this.internetAccessBreakdown = const {},
    this.eligibleBenefitCounts = const {},
    this.totalDisbursedNpr = 0,
    this.idCardStatusBreakdown = const {},
    this.grievanceStatusBreakdown = const {},
    this.facilities = const [],
  });

  final String wardId;
  final int wardNo;

  final int totalCitizens;
  final Map<String, int> sexBreakdown;

  /// '0-17' | '18-59' | '60+' -> count.
  final Map<String, int> ageBandBreakdown;

  /// pending | synced | conflict | failed -> count.
  final Map<String, int> syncStatusBreakdown;
  final Map<String, int> employmentBreakdown;
  final Map<String, int> educationBreakdown;

  final int disabilityCount;
  final Map<String, int> disabilityTypeBreakdown;

  final Map<String, int> houseTypeBreakdown;
  final Map<String, int> electricityBreakdown;
  final Map<String, int> waterSourceBreakdown;
  final Map<String, int> sanitationBreakdown;
  final Map<String, int> internetAccessBreakdown;

  /// benefit_type -> distinct citizens currently eligible.
  final Map<String, int> eligibleBenefitCounts;
  final double totalDisbursedNpr;

  final Map<String, int> idCardStatusBreakdown;
  final Map<String, int> grievanceStatusBreakdown;

  final List<WardFacility> facilities;
}

/// One public facility (hospital, school, temple, …) for the ward's
/// facility directory — lets an official see at a glance what's in the ward
/// and where, without already knowing the area.
class WardFacility {
  const WardFacility({
    required this.name,
    required this.category,
    this.nameNp,
  });

  final String name;
  final String? nameNp;

  /// Raw [PoiCategory] wire value.
  final String category;
}
