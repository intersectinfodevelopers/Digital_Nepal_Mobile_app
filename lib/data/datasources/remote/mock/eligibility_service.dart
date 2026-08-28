import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/db_constants.dart';
import 'rule_engine.dart';

/// Mock stand-in for the server's eligibility engine.
///
/// Builds a rule-evaluation context from the citizen row + satellites and
/// rewrites `eligibility_result` — one row per benefit type that has rules,
/// eligible when ANY of its rules passes, with the passing rule names kept as
/// evidence for the UI.
class EligibilityService {
  const EligibilityService({this.engine = const RuleEngine()});

  final RuleEngine engine;

  Future<void> recomputeFor(Database db, String citizenId) async {
    final citizens = await db.query(DbConstants.citizen,
        where: 'id = ?', whereArgs: [citizenId], limit: 1);
    if (citizens.isEmpty) return;
    final context = await buildContext(db, citizens.first);

    final rules = await db.query(DbConstants.eligibilityRule);
    final byBenefit = <String, List<Map<String, Object?>>>{};
    for (final rule in rules) {
      byBenefit.putIfAbsent(rule['benefit_type'] as String, () => []).add(rule);
    }

    final now = DateTime.now().toIso8601String();
    await db.delete(DbConstants.eligibilityResult,
        where: 'citizen_id = ?', whereArgs: [citizenId]);
    for (final entry in byBenefit.entries) {
      final passed = <String>[
        for (final rule in entry.value)
          if (engine.evaluate(
              (jsonDecode(rule['condition'] as String) as Map)
                  .cast<String, dynamic>(),
              context))
            (rule['name'] as String?) ?? (rule['id'] as String),
      ];
      await db.insert(DbConstants.eligibilityResult, {
        'id': const Uuid().v4(),
        'citizen_id': citizenId,
        'benefit_type': entry.key,
        'eligible': passed.isEmpty ? 0 : 1,
        'evidence': jsonEncode({'passed_rules': passed}),
        'computed_at': now,
      });
    }
  }

  /// Context map the rule conditions resolve dotted paths against.
  Future<Map<String, dynamic>> buildContext(
      Database db, Map<String, Object?> citizen) async {
    final citizenId = citizen['id'] as String;

    Future<Map<String, dynamic>?> satellite(String table) async {
      final rows = await db.query(table,
          where: 'citizen_id = ?', whereArgs: [citizenId], limit: 1);
      return rows.isEmpty ? null : rows.first.cast<String, dynamic>();
    }

    final employment = await satellite(DbConstants.employmentProfile);
    final disability = await satellite(DbConstants.disabilityProfile);
    final education = await satellite(DbConstants.educationRecord);

    Map<String, dynamic>? household;
    final householdId = citizen['household_id'] as String?;
    if (householdId != null) {
      final rows = await db.query(DbConstants.household,
          where: 'id = ?', whereArgs: [householdId], limit: 1);
      if (rows.isNotEmpty) household = rows.first.cast<String, dynamic>();
    }

    return {
      ...citizen.cast<String, dynamic>(),
      'age': RuleEngine.ageFromDob(citizen['dob'] as String?),
      if (employment != null) 'employment': employment,
      if (disability != null) 'disability': disability,
      if (education != null) 'education': education,
      if (household != null) 'household': household,
    };
  }
}
