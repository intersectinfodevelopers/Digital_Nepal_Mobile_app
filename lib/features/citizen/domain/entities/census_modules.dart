/// Census data modules from the Digital Nepal concept document (Part 3).
///
/// Each module is a small immutable value object held by `RegistrationDraft`.
/// Enum `wireName`s match the server DDL vocabulary so serialization is 1:1.
library;

import '../../../../core/constants/enums.dart' show ConstructionType;

// ═══════════════════════════ Consent (doc §7.2 step 2, §10.2) ═══════════════

enum ConsentChannel { wardOffice, field, portal, verbalWitness }

extension ConsentChannelX on ConsentChannel {
  String get label => switch (this) {
        ConsentChannel.wardOffice => 'Ward Office',
        ConsentChannel.field => 'Field',
        ConsentChannel.portal => 'Portal',
        ConsentChannel.verbalWitness => 'Verbal (with witness)',
      };

  String get wireName => switch (this) {
        ConsentChannel.wardOffice => 'WARD_OFFICE',
        ConsentChannel.field => 'FIELD',
        ConsentChannel.portal => 'PORTAL',
        ConsentChannel.verbalWitness => 'VERBAL_WITNESS',
      };

  static ConsentChannel? fromWireName(String? v) => switch (v) {
        'WARD_OFFICE' => ConsentChannel.wardOffice,
        'FIELD' => ConsentChannel.field,
        'PORTAL' => ConsentChannel.portal,
        'VERBAL_WITNESS' => ConsentChannel.verbalWitness,
        _ => null,
      };
}

class ConsentInfo {
  const ConsentInfo({this.accepted = false, this.channel, this.recordedAt});

  final bool accepted;
  final ConsentChannel? channel;
  final DateTime? recordedAt;

  ConsentInfo copyWith({
    bool? accepted,
    ConsentChannel? channel,
    DateTime? recordedAt,
  }) {
    return ConsentInfo(
      accepted: accepted ?? this.accepted,
      channel: channel ?? this.channel,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }
}

// ═══════════════════════════ Core Identity (citizen table) ══════════════════

enum Sex { male, female, other }

extension SexX on Sex {
  String get label => switch (this) {
        Sex.male => 'Male',
        Sex.female => 'Female',
        Sex.other => 'Other',
      };

  String get wireName => name.toUpperCase();
}

enum DigitalLiteracy { none, basic, intermediate, advanced }

extension DigitalLiteracyX on DigitalLiteracy {
  String get label => switch (this) {
        DigitalLiteracy.none => 'None',
        DigitalLiteracy.basic => 'Basic',
        DigitalLiteracy.intermediate => 'Intermediate',
        DigitalLiteracy.advanced => 'Advanced',
      };

  String get wireName => name.toUpperCase();
}

class CoreIdentity {
  const CoreIdentity({
    this.nameEn = '',
    this.nameNp = '',
    this.citizenshipNo = '',
    this.nid = '',
    this.passportNo = '',
    this.dob,
    this.sex,
    this.bloodGroup = '',
    this.phone = '',
    this.phoneAlt = '',
    this.email = '',
    this.tole = '',
    this.religion = '',
    this.ethnicity = '',
    this.motherTongue = '',
    this.digitalLiteracy,
    this.hasSmartphone = false,
  });

  final String nameEn;
  final String nameNp;
  final String citizenshipNo;

  /// National ID — optional at registration; verified async when offline.
  final String nid;
  final String passportNo;
  final DateTime? dob;
  final Sex? sex;
  final String bloodGroup;
  final String phone;
  final String phoneAlt;
  final String email;
  final String tole;
  final String religion;
  final String ethnicity;
  final String motherTongue;
  final DigitalLiteracy? digitalLiteracy;
  final bool hasSmartphone;

  /// Common blood group values offered by the picker (free text on the wire).
  static const List<String> bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', // ignore: require_trailing_commas
  ];

  /// Sanitized citizenship number for duplicate matching (doc: dashes/slashes
  /// stripped → alphanumeric).
  String get citizenshipNoNorm =>
      citizenshipNo.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();

  CoreIdentity copyWith({
    String? nameEn,
    String? nameNp,
    String? citizenshipNo,
    String? nid,
    String? passportNo,
    DateTime? dob,
    Sex? sex,
    String? bloodGroup,
    String? phone,
    String? phoneAlt,
    String? email,
    String? tole,
    String? religion,
    String? ethnicity,
    String? motherTongue,
    DigitalLiteracy? digitalLiteracy,
    bool? hasSmartphone,
  }) {
    return CoreIdentity(
      nameEn: nameEn ?? this.nameEn,
      nameNp: nameNp ?? this.nameNp,
      citizenshipNo: citizenshipNo ?? this.citizenshipNo,
      nid: nid ?? this.nid,
      passportNo: passportNo ?? this.passportNo,
      dob: dob ?? this.dob,
      sex: sex ?? this.sex,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      phone: phone ?? this.phone,
      phoneAlt: phoneAlt ?? this.phoneAlt,
      email: email ?? this.email,
      tole: tole ?? this.tole,
      religion: religion ?? this.religion,
      ethnicity: ethnicity ?? this.ethnicity,
      motherTongue: motherTongue ?? this.motherTongue,
      digitalLiteracy: digitalLiteracy ?? this.digitalLiteracy,
      hasSmartphone: hasSmartphone ?? this.hasSmartphone,
    );
  }
}

// ═══════════════════════ Family Tree — MVP basic links ══════════════════════

class FamilyInfo {
  const FamilyInfo({
    this.fatherName = '',
    this.fatherCitizenshipNo = '',
    this.motherName = '',
    this.motherCitizenshipNo = '',
    this.spouseName = '',
    this.spouseCitizenshipNo = '',
  });

  final String fatherName;
  final String fatherCitizenshipNo;
  final String motherName;
  final String motherCitizenshipNo;
  final String spouseName;
  final String spouseCitizenshipNo;

  FamilyInfo copyWith({
    String? fatherName,
    String? fatherCitizenshipNo,
    String? motherName,
    String? motherCitizenshipNo,
    String? spouseName,
    String? spouseCitizenshipNo,
  }) {
    return FamilyInfo(
      fatherName: fatherName ?? this.fatherName,
      fatherCitizenshipNo: fatherCitizenshipNo ?? this.fatherCitizenshipNo,
      motherName: motherName ?? this.motherName,
      motherCitizenshipNo: motherCitizenshipNo ?? this.motherCitizenshipNo,
      spouseName: spouseName ?? this.spouseName,
      spouseCitizenshipNo: spouseCitizenshipNo ?? this.spouseCitizenshipNo,
    );
  }
}

// ══════════════════ Employment — 10 categories (doc §3.2) ═══════════════════

enum EmploymentCategory {
  unemployed,
  selfEmployed,
  farmer,
  governmentEmployee,
  privateSector,
  foreignEmployment,
  student,
  homemaker,
  retired,
  disabledUnable,
}

extension EmploymentCategoryX on EmploymentCategory {
  String get label => switch (this) {
        EmploymentCategory.unemployed => 'Unemployed',
        EmploymentCategory.selfEmployed => 'Self-employed',
        EmploymentCategory.farmer => 'Farmer',
        EmploymentCategory.governmentEmployee => 'Government employee',
        EmploymentCategory.privateSector => 'Private sector',
        EmploymentCategory.foreignEmployment => 'Foreign employment (abroad)',
        EmploymentCategory.student => 'Student',
        EmploymentCategory.homemaker => 'Homemaker',
        EmploymentCategory.retired => 'Retired',
        EmploymentCategory.disabledUnable => 'Disabled / unable to work',
      };

  String get wireName => switch (this) {
        EmploymentCategory.unemployed => 'UNEMPLOYED',
        EmploymentCategory.selfEmployed => 'SELF_EMPLOYED',
        EmploymentCategory.farmer => 'FARMER',
        EmploymentCategory.governmentEmployee => 'GOVERNMENT',
        EmploymentCategory.privateSector => 'PRIVATE_SECTOR',
        EmploymentCategory.foreignEmployment => 'FOREIGN_ABROAD',
        EmploymentCategory.student => 'STUDENT',
        EmploymentCategory.homemaker => 'HOMEMAKER',
        EmploymentCategory.retired => 'RETIRED',
        EmploymentCategory.disabledUnable => 'DISABLED_UNABLE',
      };
}

enum IncomeBand {
  under5k,
  from5kTo10k,
  from10kTo25k,
  from25kTo50k,
  from50kTo100k,
  over100k,
}

extension IncomeBandX on IncomeBand {
  String get label => switch (this) {
        IncomeBand.under5k => 'Under Rs. 5,000',
        IncomeBand.from5kTo10k => 'Rs. 5,000 – 10,000',
        IncomeBand.from10kTo25k => 'Rs. 10,000 – 25,000',
        IncomeBand.from25kTo50k => 'Rs. 25,000 – 50,000',
        IncomeBand.from50kTo100k => 'Rs. 50,000 – 1 Lakh',
        IncomeBand.over100k => 'Over Rs. 1 Lakh',
      };

  String get wireName => switch (this) {
        IncomeBand.under5k => 'UNDER_5K',
        IncomeBand.from5kTo10k => '5K_10K',
        IncomeBand.from10kTo25k => '10K_25K',
        IncomeBand.from25kTo50k => '25K_50K',
        IncomeBand.from50kTo100k => '50K_100K',
        IncomeBand.over100k => 'OVER_100K',
      };
}

class EmploymentInfo {
  const EmploymentInfo({
    this.category,
    this.incomeBand,
    this.subFields = const {},
  });

  final EmploymentCategory? category;
  final IncomeBand? incomeBand;

  /// Category-specific key sub-fields (doc: JSONB sub_fields). Keys are the
  /// wire field names, values free text collected in the MVP form.
  final Map<String, String> subFields;

  EmploymentInfo copyWith({
    EmploymentCategory? category,
    IncomeBand? incomeBand,
    Map<String, String>? subFields,
  }) {
    return EmploymentInfo(
      category: category ?? this.category,
      incomeBand: incomeBand ?? this.incomeBand,
      subFields: subFields ?? this.subFields,
    );
  }
}

// ═══════════════ Household — core MVP fields (household table) ══════════════

enum HouseType { owned, rented, govt, shared, squatter }

extension HouseTypeX on HouseType {
  String get label => switch (this) {
        HouseType.owned => 'Owned',
        HouseType.rented => 'Rented',
        HouseType.govt => 'Government',
        HouseType.shared => 'Shared',
        HouseType.squatter => 'Squatter',
      };

  String get wireName => name.toUpperCase();
}

enum ElectricitySource { grid, solar, microHydro, none }

extension ElectricitySourceX on ElectricitySource {
  String get label => switch (this) {
        ElectricitySource.grid => 'Grid',
        ElectricitySource.solar => 'Solar',
        ElectricitySource.microHydro => 'Micro hydro',
        ElectricitySource.none => 'None',
      };

  String get wireName => switch (this) {
        ElectricitySource.microHydro => 'MICRO_HYDRO',
        _ => name.toUpperCase(),
      };
}

enum WaterSource { piped, well, river, rain, none }

extension WaterSourceX on WaterSource {
  String get label => switch (this) {
        WaterSource.piped => 'Piped',
        WaterSource.well => 'Well',
        WaterSource.river => 'River',
        WaterSource.rain => 'Rainwater',
        WaterSource.none => 'None',
      };

  String get wireName => name.toUpperCase();
}

enum Sanitation { private, shared, open }

extension SanitationX on Sanitation {
  String get label => switch (this) {
        Sanitation.private => 'Private toilet',
        Sanitation.shared => 'Shared toilet',
        Sanitation.open => 'Open',
      };

  String get wireName => name.toUpperCase();
}

enum InternetAccess { broadband, mobileOnly, none }

extension InternetAccessX on InternetAccess {
  String get label => switch (this) {
        InternetAccess.broadband => 'Broadband',
        InternetAccess.mobileOnly => 'Mobile data only',
        InternetAccess.none => 'None',
      };

  String get wireName => switch (this) {
        InternetAccess.mobileOnly => 'MOBILE_ONLY',
        _ => name.toUpperCase(),
      };
}

class HouseholdInfo {
  const HouseholdInfo({
    this.houseType,
    this.constructionType,
    this.roomCount,
    this.landOwned = false,
    this.landAreaRopani = '',
    this.electricity,
    this.waterSource,
    this.sanitation,
    this.internetAccess,
    this.hasBankAccount = false,
    this.bankName = '',
    this.monthlyIncomeBand,
    this.dependentCount,
  });

  final HouseType? houseType;

  /// poverty_class is intentionally absent — a server trigger computes it.
  final ConstructionType? constructionType;
  final int? roomCount;
  final bool landOwned;
  final String landAreaRopani;
  final ElectricitySource? electricity;
  final WaterSource? waterSource;
  final Sanitation? sanitation;
  final InternetAccess? internetAccess;
  final bool hasBankAccount;
  final String bankName;
  final IncomeBand? monthlyIncomeBand;
  final int? dependentCount;

  HouseholdInfo copyWith({
    HouseType? houseType,
    ConstructionType? constructionType,
    int? roomCount,
    bool? landOwned,
    String? landAreaRopani,
    ElectricitySource? electricity,
    WaterSource? waterSource,
    Sanitation? sanitation,
    InternetAccess? internetAccess,
    bool? hasBankAccount,
    String? bankName,
    IncomeBand? monthlyIncomeBand,
    int? dependentCount,
  }) {
    return HouseholdInfo(
      houseType: houseType ?? this.houseType,
      constructionType: constructionType ?? this.constructionType,
      roomCount: roomCount ?? this.roomCount,
      landOwned: landOwned ?? this.landOwned,
      landAreaRopani: landAreaRopani ?? this.landAreaRopani,
      electricity: electricity ?? this.electricity,
      waterSource: waterSource ?? this.waterSource,
      sanitation: sanitation ?? this.sanitation,
      internetAccess: internetAccess ?? this.internetAccess,
      hasBankAccount: hasBankAccount ?? this.hasBankAccount,
      bankName: bankName ?? this.bankName,
      monthlyIncomeBand: monthlyIncomeBand ?? this.monthlyIncomeBand,
      dependentCount: dependentCount ?? this.dependentCount,
    );
  }
}
