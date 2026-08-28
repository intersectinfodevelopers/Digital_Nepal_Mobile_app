import 'package:flutter_test/flutter_test.dart';
import 'package:platform_mobile/data/datasources/remote/mock/rule_engine.dart';

void main() {
  const engine = RuleEngine();

  final context = {
    'age': 70,
    'sex': 'FEMALE',
    'employment': {'category': 'UNEMPLOYED'},
    'household': {'monthly_income_band': '5K_10K'},
    'disability': {'disability_type': 'PHYSICAL', 'severity_body': 3},
  };

  test('all-clauses must pass', () {
    expect(
      engine.evaluate({
        'all': [
          {'field': 'age', 'op': 'gte', 'value': 68},
          {'field': 'sex', 'op': 'eq', 'value': 'FEMALE'},
        ],
      }, context),
      isTrue,
    );
    expect(
      engine.evaluate({
        'all': [
          {'field': 'age', 'op': 'gte', 'value': 68},
          {'field': 'sex', 'op': 'eq', 'value': 'MALE'},
        ],
      }, context),
      isFalse,
    );
  });

  test('dotted paths, in, exists, lte', () {
    expect(
      engine.evaluate({
        'all': [
          {
            'field': 'household.monthly_income_band',
            'op': 'in',
            'value': ['UNDER_5K', '5K_10K'],
          },
        ],
      }, context),
      isTrue,
    );
    expect(
      engine.evaluate({
        'all': [
          {'field': 'disability.disability_type', 'op': 'exists'},
        ],
      }, context),
      isTrue,
    );
    expect(
      engine.evaluate({
        'all': [
          {'field': 'age', 'op': 'lte', 'value': 59},
        ],
      }, context),
      isFalse,
    );
  });

  test('missing path resolves to null and fails non-exists ops', () {
    expect(
      engine.evaluate({
        'all': [
          {'field': 'education.level', 'op': 'eq', 'value': 'NO_FORMAL'},
        ],
      }, context),
      isFalse,
    );
  });

  test('empty condition never matches', () {
    expect(engine.evaluate({'all': []}, context), isFalse);
  });
}
