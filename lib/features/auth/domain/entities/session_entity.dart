import '../../../../core/permissions/permission_flags.dart';

class SessionEntity {
  const SessionEntity({
    required this.baseUrl,
    required this.username,
    required this.cookieHeader,
    this.roles = const <String>[],
    this.permissions = const <String, PermissionFlags>{},
    this.hasDeskAccess = false,
  });

  final String baseUrl;
  final String username;
  final String cookieHeader;
  final List<String> roles;
  final Map<String, PermissionFlags> permissions;
  final bool hasDeskAccess;

  SessionEntity copyWith({
    String? baseUrl,
    String? username,
    String? cookieHeader,
    List<String>? roles,
    Map<String, PermissionFlags>? permissions,
    bool? hasDeskAccess,
  }) {
    return SessionEntity(
      baseUrl: baseUrl ?? this.baseUrl,
      username: username ?? this.username,
      cookieHeader: cookieHeader ?? this.cookieHeader,
      roles: roles ?? this.roles,
      permissions: permissions ?? this.permissions,
      hasDeskAccess: hasDeskAccess ?? this.hasDeskAccess,
    );
  }
}
