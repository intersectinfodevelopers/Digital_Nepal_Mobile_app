import 'package:flutter_test/flutter_test.dart';
import 'package:platform_mobile/features/citizen/domain/entities/registration_draft.dart';
import 'package:platform_mobile/features/citizen/domain/repositories/citizen_repository.dart';
import 'package:platform_mobile/features/citizen/domain/usecases/register_citizen.dart';

class _NoopRepository implements CitizenRepository {
  @override
  Future<SubmissionOutcome> registerCitizen(RegistrationDraft draft) async =>
      SubmissionOutcome.queuedOffline;
}

void main() {
  final usecase = RegisterCitizen(_NoopRepository());

  RegistrationDraft consentedDraft() => RegistrationDraft(
        consent: ConsentInfo(
          accepted: true,
          channel: ConsentChannel.wardOffice,
          recordedAt: DateTime(2026, 7, 1),
        ),
      );

  group('§14 validation', () {
    test('consent is mandatory', () {
      expect(usecase.validate(const RegistrationDraft()), isNotNull);
      expect(usecase.validate(consentedDraft()), isNull);
    });

    test('education abroad requires a country', () {
      final draft = consentedDraft().copyWith(
        educationLevel: EducationLevel.bachelor,
        studyAbroad: true,
      );
      expect(usecase.validate(draft), contains('country'));
      expect(
        usecase.validate(draft.copyWith(abroadCountry: 'India')),
        isNull,
      );
    });

    test('local education requires a study ward', () {
      final draft = consentedDraft().copyWith(
        educationLevel: EducationLevel.secondary9to10,
      );
      expect(usecase.validate(draft), contains('ward'));
      expect(
        usecase.validate(draft.copyWith(studyLocationWard: 'ward-1')),
        isNull,
      );
    });

    test('NO_FORMAL needs neither country nor ward', () {
      final draft = consentedDraft().copyWith(
        educationLevel: EducationLevel.noFormal,
      );
      expect(usecase.validate(draft), isNull);
    });
  });

  group('§8 exact wire values', () {
    test('employment categories', () {
      expect(EmploymentCategory.governmentEmployee.wireName, 'GOVERNMENT');
      expect(EmploymentCategory.privateSector.wireName, 'PRIVATE_SECTOR');
      expect(EmploymentCategory.foreignEmployment.wireName, 'FOREIGN_ABROAD');
    });

    test('income bands', () {
      expect(
        IncomeBand.values.map((b) => b.wireName),
        ['UNDER_5K', '5K_10K', '10K_25K', '25K_50K', '50K_100K', 'OVER_100K'],
      );
    });

    test('education levels', () {
      expect(EducationLevel.noFormal.wireName, 'NO_FORMAL');
      expect(EducationLevel.basic1to5.wireName, 'BASIC_1_5');
      expect(
          EducationLevel.technicalCertificate.wireName, 'TECHNICAL_CERTIFICATE');
    });

    test('disability types', () {
      expect(
        DisabilityType.values.map((t) => t.wireName),
        [
          'PHYSICAL',
          'SENSORY_VISION',
          'SENSORY_HEARING',
          'INTELLECTUAL',
          'PSYCHOSOCIAL',
          'SPEECH',
          'MULTIPLE',
        ],
      );
    });

    test('consent channels', () {
      expect(
        ConsentChannel.values.map((c) => c.wireName),
        ['WARD_OFFICE', 'FIELD', 'PORTAL', 'VERBAL_WITNESS'],
      );
    });
  });
}
