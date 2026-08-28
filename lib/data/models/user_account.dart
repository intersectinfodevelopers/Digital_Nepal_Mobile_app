import '../../core/constants/enums.dart';

/// Row of the local `users` table / body of GET /auth/me.
class UserAccount {
  const UserAccount({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.jurisdictionType,
    this.wardId,
    this.municipalityId,
  });

  final String id;
  final String username;
  final String fullName;
  final UserRole role;
  final JurisdictionType jurisdictionType;
  final String? wardId;
  final String? municipalityId;

  bool get isWardAdmin => role == UserRole.wardAdmin;
  bool get isLocalBodyAdmin => role == UserRole.localBodyAdmin;

  /// Province/Central users use the web dashboards, not this app.
  bool get isMobileRole => isWardAdmin || isLocalBodyAdmin;

  factory UserAccount.fromMap(Map<String, dynamic> map) => UserAccount(
        id: map['id'] as String,
        username: map['username'] as String,
        fullName: map['full_name'] as String,
        role: UserRole.fromValue(map['role'] as String),
        jurisdictionType:
            JurisdictionType.fromValue(map['jurisdiction_type'] as String),
        wardId: map['ward_id'] as String?,
        municipalityId: map['municipality_id'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'username': username,
        'full_name': fullName,
        'role': role.value,
        'jurisdiction_type': jurisdictionType.value,
        'ward_id': wardId,
        'municipality_id': municipalityId,
      };
}

/// Body of POST /auth/login and /auth/refresh.
class AuthResponse {
  const AuthResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final UserAccount user;

  factory AuthResponse.fromMap(Map<String, dynamic> map) => AuthResponse(
        accessToken: map['access_token'] as String,
        refreshToken: map['refresh_token'] as String,
        user: UserAccount.fromMap(map['user'] as Map<String, dynamic>),
      );

  Map<String, dynamic> toMap() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'user': user.toMap(),
      };
}
