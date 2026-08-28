import '../constants/enums.dart';

/// PII masking by role (brief §13). Ward staff see the NID's last 4 digits;
/// Local Body Admins see it in full (an audited action server-side).
String maskNid(String? nid, UserRole? role) {
  if (nid == null || nid.isEmpty) return '—';
  if (role == UserRole.localBodyAdmin) return nid;
  if (nid.length <= 4) return nid;
  return '${'•' * (nid.length - 4)}${nid.substring(nid.length - 4)}';
}

/// Whole-year age from an ISO date-of-birth string, or null.
int? ageFromDob(String? dobIso) {
  if (dobIso == null || dobIso.isEmpty) return null;
  final dob = DateTime.tryParse(dobIso);
  if (dob == null) return null;
  final now = DateTime.now();
  var age = now.year - dob.year;
  if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
    age--;
  }
  return age;
}
