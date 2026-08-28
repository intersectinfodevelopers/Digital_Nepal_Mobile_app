/// Tiny condition-expression evaluator for the mock eligibility engine.
///
/// A rule condition is `{"all": [ {field, op, value?}, … ]}` — every clause
/// must pass. `field` is a dotted path into the citizen context map (e.g.
/// `employment.category`, `age`, `disability.severity_body`). Supported ops:
/// eq, ne, gte, lte, in, exists. The real engine is server-side; this only
/// exists so eligibility screens have plausible cached results to render.
class RuleEngine {
  const RuleEngine();

  bool evaluate(Map<String, dynamic> condition, Map<String, dynamic> context) {
    final clauses = (condition['all'] as List?) ?? const [];
    for (final raw in clauses) {
      final clause = (raw as Map).cast<String, dynamic>();
      if (!_clause(clause, context)) return false;
    }
    return clauses.isNotEmpty;
  }

  bool _clause(Map<String, dynamic> clause, Map<String, dynamic> context) {
    final actual = _resolve(clause['field'] as String, context);
    final expected = clause['value'];
    switch (clause['op'] as String) {
      case 'exists':
        return actual != null;
      case 'eq':
        return actual == expected;
      case 'ne':
        return actual != expected;
      case 'gte':
        return actual is num &&
            expected is num &&
            actual.toDouble() >= expected.toDouble();
      case 'lte':
        return actual is num &&
            expected is num &&
            actual.toDouble() <= expected.toDouble();
      case 'in':
        return (expected as List).contains(actual);
      default:
        return false;
    }
  }

  Object? _resolve(String path, Map<String, dynamic> context) {
    Object? node = context;
    for (final part in path.split('.')) {
      if (node is! Map) return null;
      node = node[part];
    }
    return node;
  }

  /// Age in whole years from an ISO date string, or null.
  static int? ageFromDob(String? dobIso) {
    if (dobIso == null || dobIso.isEmpty) return null;
    final dob = DateTime.tryParse(dobIso);
    if (dob == null) return null;
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age;
  }
}
