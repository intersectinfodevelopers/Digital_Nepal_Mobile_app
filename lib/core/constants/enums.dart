/// Central enum catalog (build brief §8).
///
/// Every enum that crosses a wire or a DB column lives here with its EXACT
/// CHECK-constraint string in [value] and a `fromValue` factory. Census-module
/// enums that predate this file (Sex, EmploymentCategory, HouseType, …) live
/// with their value objects in `features/citizen/domain/entities/` — their
/// `wireName`s follow the same §8 catalog.
library;

/// Sync engine phase (UI-facing machine state, not a wire value).
enum SyncStatus {
  idle,
  pending,
  syncing,
  failed,
  completed,
}

/// Per-record sync bookkeeping — lowercase on the wire/DB (§8).
enum RecordSyncStatus {
  pending('pending'),
  synced('synced'),
  conflict('conflict'),
  failed('failed');

  const RecordSyncStatus(this.value);
  final String value;

  static RecordSyncStatus fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        pending => 'Pending sync',
        synced => 'Synced',
        conflict => 'Conflict',
        failed => 'Failed',
      };
}

enum RegistrationChannel {
  onlineMobile('ONLINE_MOBILE'),
  offlineMobile('OFFLINE_MOBILE'),
  web('WEB');

  const RegistrationChannel(this.value);
  final String value;

  static RegistrationChannel fromValue(String v) =>
      values.firstWhere((e) => e.value == v);
}

enum UserRole {
  wardAdmin('WARD_ADMIN'),
  localBodyAdmin('LOCAL_BODY_ADMIN'),
  provinceAdmin('PROVINCE_ADMIN'),
  centralAdmin('CENTRAL_ADMIN');

  const UserRole(this.value);
  final String value;

  static UserRole fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        wardAdmin => 'Ward Admin',
        localBodyAdmin => 'Local Body Admin',
        provinceAdmin => 'Province Admin',
        centralAdmin => 'Central Admin',
      };
}

enum JurisdictionType {
  ward('WARD'),
  municipality('MUNICIPALITY'),
  province('PROVINCE'),
  national('NATIONAL');

  const JurisdictionType(this.value);
  final String value;

  static JurisdictionType fromValue(String v) =>
      values.firstWhere((e) => e.value == v);
}

enum MunicipalityType {
  ruralMunicipality('RURAL_MUNICIPALITY'),
  municipality('MUNICIPALITY'),
  subMetropolitan('SUB_METROPOLITAN'),
  metropolitan('METROPOLITAN');

  const MunicipalityType(this.value);
  final String value;

  static MunicipalityType fromValue(String v) =>
      values.firstWhere((e) => e.value == v);
}

enum EditApprovalStatus {
  pendingApproval('PENDING_APPROVAL'),
  approved('APPROVED'),
  rejected('REJECTED'),
  caoReview('CAO_REVIEW');

  const EditApprovalStatus(this.value);
  final String value;

  static EditApprovalStatus fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        pendingApproval => 'Pending approval',
        approved => 'Approved',
        rejected => 'Rejected',
        caoReview => 'CAO review',
      };
}

enum IdCardType {
  unemployment('UNEMPLOYMENT'),
  disability('DISABILITY'),
  seniorCitizen('SENIOR_CITIZEN'),
  singleWoman('SINGLE_WOMAN'),
  farmer('FARMER'),
  poverty('POVERTY');

  const IdCardType(this.value);
  final String value;

  static IdCardType fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        unemployment => 'Unemployment ID',
        disability => 'Disability ID',
        seniorCitizen => 'Senior Citizen ID',
        singleWoman => 'Single Woman ID',
        farmer => 'Farmer ID',
        poverty => 'Poverty ID',
      };

  String get labelNp => switch (this) {
        unemployment => 'बेरोजगार परिचयपत्र',
        disability => 'अपाङ्गता परिचयपत्र',
        seniorCitizen => 'जेष्ठ नागरिक परिचयपत्र',
        singleWoman => 'एकल महिला परिचयपत्र',
        farmer => 'किसान परिचयपत्र',
        poverty => 'गरिबी परिचयपत्र',
      };
}

/// 12-state ID card machine (§8) — transitions happen server-side (mock);
/// the app only renders the current state and calls the action endpoints.
enum IdCardStatus {
  initiated('INITIATED'),
  pendingApproval('PENDING_APPROVAL'),
  caoReview('CAO_REVIEW'),
  pdfGeneration('PDF_GENERATION'),
  qrSigned('QR_SIGNED'),
  smsPending('SMS_PENDING'),
  approved('APPROVED'),
  rejected('REJECTED'),
  collected('COLLECTED'),
  expired('EXPIRED'),
  revoked('REVOKED'),
  pdfError('PDF_ERROR');

  const IdCardStatus(this.value);
  final String value;

  static IdCardStatus fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        initiated => 'Initiated',
        pendingApproval => 'Pending approval',
        caoReview => 'CAO review',
        pdfGeneration => 'Generating PDF',
        qrSigned => 'QR signed',
        smsPending => 'SMS pending',
        approved => 'Approved',
        rejected => 'Rejected',
        collected => 'Collected',
        expired => 'Expired',
        revoked => 'Revoked',
        pdfError => 'PDF error',
      };

  /// States a Ward Admin may mark as collected from.
  bool get isCollectable => this == approved;

  bool get isTerminal =>
      this == collected || this == expired || this == revoked || this == rejected;
}

enum GrievanceCategory {
  dataInaccuracy('DATA_INACCURACY'),
  benefitDenial('BENEFIT_DENIAL'),
  idCardIssue('ID_CARD_ISSUE'),
  privacyViolation('PRIVACY_VIOLATION'),
  systemAccess('SYSTEM_ACCESS'),
  other('OTHER');

  const GrievanceCategory(this.value);
  final String value;

  static GrievanceCategory fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        dataInaccuracy => 'Data inaccuracy',
        benefitDenial => 'Benefit denial',
        idCardIssue => 'ID card issue',
        privacyViolation => 'Privacy violation',
        systemAccess => 'System access',
        other => 'Other',
      };

  String get labelNp => switch (this) {
        dataInaccuracy => 'तथ्याङ्क त्रुटि',
        benefitDenial => 'सुविधा अस्वीकार',
        idCardIssue => 'परिचयपत्र समस्या',
        privacyViolation => 'गोपनीयता उल्लङ्घन',
        systemAccess => 'प्रणाली पहुँच',
        other => 'अन्य',
      };
}

enum GrievanceStatus {
  received('RECEIVED'),
  inProgress('IN_PROGRESS'),
  resolvedWard('RESOLVED_WARD'),
  referredJudicial('REFERRED_JUDICIAL'),
  resolvedJudicial('RESOLVED_JUDICIAL'),
  referredBoard('REFERRED_BOARD'),
  resolvedBoard('RESOLVED_BOARD'),
  referredCommission('REFERRED_COMMISSION'),
  closed('CLOSED'),
  reopened('REOPENED'),
  closedInvalid('CLOSED_INVALID');

  const GrievanceStatus(this.value);
  final String value;

  static GrievanceStatus fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        received => 'Received',
        inProgress => 'In progress',
        resolvedWard => 'Resolved (ward)',
        referredJudicial => 'Referred to judicial committee',
        resolvedJudicial => 'Resolved (judicial)',
        referredBoard => 'Referred to board',
        resolvedBoard => 'Resolved (board)',
        referredCommission => 'Referred to commission',
        closed => 'Closed',
        reopened => 'Reopened',
        closedInvalid => 'Closed (invalid)',
      };

  bool get isClosed => this == closed || this == closedInvalid;
}

enum BenefitType {
  unemploymentId('UNEMPLOYMENT_ID'),
  disabilityId('DISABILITY_ID'),
  seniorCitizenAllowance('SENIOR_CITIZEN_ALLOWANCE'),
  singleWomanAllowance('SINGLE_WOMAN_ALLOWANCE'),
  foodSubsidy('FOOD_SUBSIDY'),
  healthInsuranceSubsidy('HEALTH_INSURANCE_SUBSIDY');

  const BenefitType(this.value);
  final String value;

  static BenefitType fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        unemploymentId => 'Unemployment ID',
        disabilityId => 'Disability ID',
        seniorCitizenAllowance => 'Senior citizen allowance',
        singleWomanAllowance => 'Single woman allowance',
        foodSubsidy => 'Food subsidy',
        healthInsuranceSubsidy => 'Health insurance subsidy',
      };
}

enum DisbursementMethod {
  cash('CASH'),
  bankTransfer('BANK_TRANSFER'),
  cheque('CHEQUE'),
  mobileWallet('MOBILE_WALLET');

  const DisbursementMethod(this.value);
  final String value;

  static DisbursementMethod fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        cash => 'Cash',
        bankTransfer => 'Bank transfer',
        cheque => 'Cheque',
        mobileWallet => 'Mobile wallet',
      };
}

enum SyncBatchStatus {
  processing('PROCESSING'),
  completed('COMPLETED'),
  failed('FAILED');

  const SyncBatchStatus(this.value);
  final String value;

  static SyncBatchStatus fromValue(String v) =>
      values.firstWhere((e) => e.value == v);
}

enum ConflictResolution {
  pendingReview('PENDING_REVIEW'),
  resolvedServer('RESOLVED_SERVER'),
  resolvedDevice('RESOLVED_DEVICE'),
  resolvedMerge('RESOLVED_MERGE');

  const ConflictResolution(this.value);
  final String value;

  static ConflictResolution fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        pendingReview => 'Pending review',
        resolvedServer => 'Kept server version',
        resolvedDevice => 'Kept device version',
        resolvedMerge => 'Merged',
      };
}

enum FamilyRelationType {
  father('FATHER'),
  mother('MOTHER'),
  spouse('SPOUSE'),
  child('CHILD');

  const FamilyRelationType(this.value);
  final String value;

  static FamilyRelationType fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        father => 'Father',
        mother => 'Mother',
        spouse => 'Spouse',
        child => 'Child',
      };

  String get labelNp => switch (this) {
        father => 'बुबा',
        mother => 'आमा',
        spouse => 'पति/पत्नी',
        child => 'सन्तान',
      };
}

/// family.link_status — lowercase on the wire (§8).
enum FamilyLinkStatus {
  pending('pending'),
  linked('linked'),
  unresolvable('unresolvable');

  const FamilyLinkStatus(this.value);
  final String value;

  static FamilyLinkStatus fromValue(String v) =>
      values.firstWhere((e) => e.value == v);
}

enum InstitutionType {
  government('GOVERNMENT'),
  private('PRIVATE'),
  community('COMMUNITY'),
  religious('RELIGIOUS'),
  other('OTHER');

  const InstitutionType(this.value);
  final String value;

  static InstitutionType fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        government => 'Government',
        private => 'Private',
        community => 'Community',
        religious => 'Religious',
        other => 'Other',
      };
}

enum ScholarshipType {
  full('FULL'),
  partial('PARTIAL'),
  stipend('STIPEND'),
  loan('LOAN');

  const ScholarshipType(this.value);
  final String value;

  static ScholarshipType fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        full => 'Full',
        partial => 'Partial',
        stipend => 'Stipend',
        loan => 'Loan',
      };
}

enum ConstructionType {
  rcc('RCC'),
  brick('BRICK'),
  stone('STONE'),
  mud('MUD'),
  wood('WOOD'),
  temporary('TEMPORARY');

  const ConstructionType(this.value);
  final String value;

  static ConstructionType fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        rcc => 'RCC',
        brick => 'Brick',
        stone => 'Stone',
        mud => 'Mud',
        wood => 'Wood',
        temporary => 'Temporary',
      };
}

/// household.poverty_class — read-only on device (server trigger computes).
enum PovertyClass {
  below('BELOW'),
  near('NEAR'),
  above('ABOVE');

  const PovertyClass(this.value);
  final String value;

  static PovertyClass fromValue(String v) =>
      values.firstWhere((e) => e.value == v);
}

enum RiskZone {
  flood('FLOOD'),
  landslide('LANDSLIDE'),
  earthquake('EARTHQUAKE'),
  fire('FIRE'),
  none('NONE');

  const RiskZone(this.value);
  final String value;

  static RiskZone fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        flood => 'Flood',
        landslide => 'Landslide',
        earthquake => 'Earthquake',
        fire => 'Fire',
        none => 'None',
      };
}

/// Ward point-of-interest category (Map tab; app-local, not in the §8
/// server catalog).
enum PoiCategory {
  hospital('HOSPITAL'),
  temple('TEMPLE'),
  school('SCHOOL'),
  government('GOVERNMENT'),
  heritage('HERITAGE'),
  park('PARK'),
  other('OTHER');

  const PoiCategory(this.value);
  final String value;

  static PoiCategory fromValue(String v) =>
      values.firstWhere((e) => e.value == v, orElse: () => other);

  String get label => switch (this) {
        hospital => 'Hospital',
        temple => 'Temple',
        school => 'School',
        government => 'Government',
        heritage => 'Heritage',
        park => 'Park',
        other => 'Landmark',
      };

  String get labelNp => switch (this) {
        hospital => 'अस्पताल',
        temple => 'मन्दिर',
        school => 'विद्यालय',
        government => 'सरकारी कार्यालय',
        heritage => 'सम्पदा',
        park => 'पार्क',
        other => 'स्थल',
      };
}

enum RoadTypeToHighway {
  highway('HIGHWAY'),
  gravel('GRAVEL'),
  dirt('DIRT'),
  footpath('FOOTPATH'),
  none('NONE');

  const RoadTypeToHighway(this.value);
  final String value;

  static RoadTypeToHighway fromValue(String v) =>
      values.firstWhere((e) => e.value == v);

  String get label => switch (this) {
        highway => 'Highway',
        gravel => 'Gravel',
        dirt => 'Dirt',
        footpath => 'Footpath',
        none => 'None',
      };
}
