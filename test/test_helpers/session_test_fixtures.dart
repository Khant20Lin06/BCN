import 'package:frappe_mobile_item_app/core/permissions/permission_flags.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/session_entity.dart';

SessionEntity buildSession({
  String username = 'cashier@example.com',
  List<String> roles = const <String>[],
  Map<String, PermissionFlags> permissions = const <String, PermissionFlags>{},
  bool hasDeskAccess = true,
}) {
  return SessionEntity(
    baseUrl: 'https://erp.example.com',
    username: username,
    cookieHeader: 'sid=test',
    roles: roles,
    permissions: permissions,
    hasDeskAccess: hasDeskAccess,
  );
}

const PermissionFlags readOnlyPermission = PermissionFlags(
  read: true,
  select: true,
);

const PermissionFlags createReadPermission = PermissionFlags(
  read: true,
  select: true,
  create: true,
);

const PermissionFlags fullCrudPermission = PermissionFlags(
  read: true,
  select: true,
  create: true,
  write: true,
  delete: true,
  submit: true,
  cancel: true,
  amend: true,
  report: true,
  print: true,
  email: true,
  share: true,
);
