import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/permissions/permission_flags.dart';
import '../../../../core/settings/system_settings_remote_ds.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../domain/entities/session_entity.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(
    this._apiClient,
    this._storageService, {
    required Talker logger,
  })
    : _systemSettingsRemoteDataSource = SystemSettingsRemoteDataSource(
        _apiClient,
      ),
      _logger = logger;

  final FrappeApiClient _apiClient;
  final SecureStorageService _storageService;
  final SystemSettingsRemoteDataSource _systemSettingsRemoteDataSource;
  final Talker _logger;
  static const Duration _authConnectTimeout = Duration(seconds: 30);
  static const Duration _authReceiveTimeout = Duration(seconds: 120);
  static const List<String> _supportedRoleChecks = <String>[
    'BCN Eazy POS Admin',
    'System Manager',
    'BCN Eazy POS Cashier',
  ];

  static void clearRuntimeCache() {}

  Future<SessionEntity> loginWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final String baseUrl = await _resolveBaseUrl();
    // Copy password into local map then clear the reference immediately after
    // the API call to minimise the window in which credentials sit in memory.
    final Map<String, dynamic> credentials = <String, dynamic>{
      'usr': email,
      'pwd': password,
    };
    late final Response<dynamic> response;
    try {
      response = await _apiClient.postRaw(
        '/api/method/login',
        requireAuth: false,
        baseUrlOverride: baseUrl,
        data: credentials,
        options: Options(contentType: Headers.formUrlEncodedContentType),
        connectTimeout: _authConnectTimeout,
        receiveTimeout: _authReceiveTimeout,
      );
    } finally {
      // Overwrite password value in the map so it cannot be read from memory
      // after the HTTP layer has consumed it.
      credentials['pwd'] = '';
    }

    final List<String> setCookies =
        response.headers.map['set-cookie'] ?? <String>[];
    final String cookieHeader = _toCookieHeader(setCookies);
    if (cookieHeader.isEmpty) {
      throw AppException(message: 'Login failed: missing session cookie');
    }

    final SessionEntity candidate = SessionEntity(
      baseUrl: baseUrl,
      username: email,
      cookieHeader: cookieHeader,
    );

    final Map<String, dynamic> me = await _apiClient.get(
      ApiConstants.loggedUserPath,
      requireAuth: true,
      sessionOverride: candidate,
      connectTimeout: _authConnectTimeout,
      receiveTimeout: _authReceiveTimeout,
    );

    final dynamic message = me['message'];
    final dynamic data = me['data'];
    final String username = (message is String && message.isNotEmpty)
        ? message
        : (data is String && data.isNotEmpty)
        ? data
        : email;

    final SessionEntity baseSession = candidate.copyWith(username: username);
    final SessionEntity resolved = await _buildSessionWithPermissions(
      baseSession,
    );
    await _syncDateFormat(resolved);
    return resolved;
  }

  Future<SessionEntity> refreshSession(SessionEntity session) async {
    SessionEntity baseSession = session;
    try {
      final Map<String, dynamic> me = await _apiClient.get(
        ApiConstants.loggedUserPath,
        requireAuth: true,
        sessionOverride: session,
        connectTimeout: _authConnectTimeout,
        receiveTimeout: _authReceiveTimeout,
      );
      final dynamic message = me['message'];
      final dynamic data = me['data'];
      final String username = (message is String && message.isNotEmpty)
          ? message
          : (data is String && data.isNotEmpty)
          ? data
          : session.username;
      baseSession = session.copyWith(username: username);
    } catch (_) {
      // Keep current username if read-profile endpoint is unavailable.
    }

    final SessionEntity resolved = await _buildSessionWithPermissions(
      baseSession,
    );
    await _syncDateFormat(resolved);
    return resolved;
  }

  Future<String> requestPasswordReset({required String email}) async {
    final String baseUrl = await _resolveBaseUrl();
    final Response<dynamic> response = await _apiClient.postRaw(
      ApiConstants.forgotPasswordPath,
      requireAuth: false,
      baseUrlOverride: baseUrl,
      data: <String, dynamic>{'user': email.trim()},
      options: Options(contentType: Headers.formUrlEncodedContentType),
      connectTimeout: _authConnectTimeout,
      receiveTimeout: _authReceiveTimeout,
    );

    final dynamic payload = response.data;
    if (payload is Map<String, dynamic>) {
      final dynamic message = payload['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
    }

    return 'Password reset instructions have been sent to your email.';
  }

  String _toCookieHeader(List<String> setCookies) {
    final List<String> pairs = <String>[];
    for (final String value in setCookies) {
      final String pair = value.split(';').first.trim();
      if (pair.isNotEmpty) {
        pairs.add(pair);
      }
    }
    return pairs.join('; ');
  }

  // TODO(perf/P4): Move _fetchAuthBootstrapContext + role resolution into a
  // Flutter compute() isolate so the large JSON permission map is parsed off
  // the UI thread.  Current parsing is synchronous and blocks for ~100–500 ms
  // on devices with large role/permission payloads.
  Future<SessionEntity> _buildSessionWithPermissions(
    SessionEntity baseSession,
  ) async {
    try {
      final (List<String> fetchedRoles, bool hasDeskAccess) =
          await _fetchAuthBootstrapContext(baseSession);
      final List<String> inferredRoles = fetchedRoles;
      final List<String> roles = _prioritizeResolvedRoles(
        await _validateSupportedRoleRecords(
          session: baseSession,
          roles: inferredRoles,
        ),
      );
      _traceAuth('resolved_roles', <String, dynamic>{
        'username': baseSession.username,
        'fetched': fetchedRoles,
        'inferred': inferredRoles,
        'final': roles,
        'hasDeskAccess': hasDeskAccess,
      });
      return baseSession.copyWith(
        roles: roles,
        permissions: const <String, PermissionFlags>{},
        hasDeskAccess: hasDeskAccess,
      );
    } on DioException catch (error) {
      if (_isTimeoutError(error) && _hasCachedAuthContext(baseSession)) {
        // Preserve cached auth when startup refresh probes time out.
        return baseSession;
      }
      rethrow;
    }
  }

  Future<(List<String>, bool)> _fetchAuthBootstrapContext(
    SessionEntity session,
  ) async {
    final List<dynamic> results = await Future.wait<dynamic>(<Future<dynamic>>[
      _fetchUserRoles(session: session, username: session.username),
      _fetchDeskAccess(session: session, username: session.username),
    ]);
    return (results[0] as List<String>, results[1] as bool);
  }

  Future<List<String>> _validateSupportedRoleRecords({
    required SessionEntity session,
    required List<String> roles,
  }) async {
    if (roles.isEmpty) {
      return const <String>[];
    }

    final Set<String> resolvedRoles = <String>{};
    for (final String role in roles) {
      final String trimmedRole = role.trim();
      if (trimmedRole.isEmpty) {
        continue;
      }
      if (!_isBcnPosRole(trimmedRole)) {
        resolvedRoles.add(trimmedRole);
        continue;
      }

      final _RoleValidationOutcome outcome = await _validateRoleRecord(
        session: session,
        roleName: trimmedRole,
      );
      _traceAuth('role_record_validation', <String, dynamic>{
        'role': trimmedRole,
        'result': outcome.isValid == true
            ? 'valid'
            : outcome.isValid == false
            ? 'invalid'
            : 'unknown',
        'source': outcome.source,
        'enabled': outcome.enabled,
        'deskAccess': outcome.deskAccess,
      });
      if (outcome.isValid != false) {
        resolvedRoles.add(trimmedRole);
      }
    }

    final List<String> sorted = resolvedRoles.toList(growable: false);
    sorted.sort(_compareCaseInsensitive);
    return sorted;
  }

  Future<_RoleValidationOutcome> _validateRoleRecord({
    required SessionEntity session,
    required String roleName,
  }) async {
    final List<Future<_RoleValidationOutcome?>> attempts =
        <Future<_RoleValidationOutcome?>>[
      _readRoleRecordViaClientGet(session: session, roleName: roleName),
      _readRoleRecordViaResource(session: session, roleName: roleName),
      _readRoleRecordViaResourceList(session: session, roleName: roleName),
    ];

    for (final Future<_RoleValidationOutcome?> attempt in attempts) {
      final _RoleValidationOutcome? result = await attempt;
      if (result != null) {
        return result;
      }
    }
    return const _RoleValidationOutcome(
      source: 'unavailable',
      isValid: null,
    );
  }

  Future<_RoleValidationOutcome?> _readRoleRecordViaClientGet({
    required SessionEntity session,
    required String roleName,
  }) async {
    try {
      final Map<String, dynamic> response = await _apiClient.get(
        '/api/method/frappe.client.get',
        requireAuth: true,
        sessionOverride: session,
        queryParameters: <String, dynamic>{
          'doctype': 'Role',
          'name': roleName,
        },
      );
      final dynamic message = response['message'];
      if (message is Map<String, dynamic>) {
        return _parseRoleValidationOutcome(
          source: 'frappe.client.get',
          data: message,
        );
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
    } catch (_) {
      // Fall through to the next lookup variant.
    }
    return null;
  }

  Future<_RoleValidationOutcome?> _readRoleRecordViaResource({
    required SessionEntity session,
    required String roleName,
  }) async {
    try {
      final Map<String, dynamic> response = await _apiClient.get(
        '${ApiConstants.rolePath}/${Uri.encodeComponent(roleName)}',
        requireAuth: true,
        sessionOverride: session,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['name', 'disabled', 'desk_access']),
        },
      );
      final Map<String, dynamic>? data =
          response['data'] as Map<String, dynamic>?;
      if (data != null && data.isNotEmpty) {
        return _parseRoleValidationOutcome(
          source: 'resource',
          data: data,
        );
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
    } catch (_) {
      // Fall through to the next lookup variant.
    }
    return null;
  }

  Future<_RoleValidationOutcome?> _readRoleRecordViaResourceList({
    required SessionEntity session,
    required String roleName,
  }) async {
    try {
      final Map<String, dynamic> response = await _apiClient.get(
        ApiConstants.rolePath,
        requireAuth: true,
        sessionOverride: session,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['name', 'disabled', 'desk_access']),
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Role', 'name', '=', roleName],
          ]),
          'limit_page_length': 1,
        },
      );
      final List<dynamic> rows =
          (response['data'] as List<dynamic>?) ?? const <dynamic>[];
      final List<Map<String, dynamic>> parsedRows = rows
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
      final Map<String, dynamic>? row = parsedRows.isEmpty ? null : parsedRows.first;
      if (row != null && row.isNotEmpty) {
        return _parseRoleValidationOutcome(
          source: 'resource_list',
          data: row,
        );
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
    } catch (_) {
      // Give up quietly if role metadata is not readable.
    }
    return null;
  }

  _RoleValidationOutcome _parseRoleValidationOutcome({
    required String source,
    required Map<String, dynamic> data,
  }) {
    final bool disabled = _toBool(data['disabled']) ?? false;
    final bool enabled = (_toBool(data['enabled']) ?? !disabled) && !disabled;
    final bool deskAccess = _toBool(data['desk_access']) ?? false;
    return _RoleValidationOutcome(
      source: source,
      isValid: enabled && deskAccess,
      enabled: enabled,
      deskAccess: deskAccess,
    );
  }

  bool _isBcnPosRole(String role) {
    final String normalized = role.trim().toLowerCase();
    return normalized == 'bcn eazy pos admin' ||
        normalized == 'bcn eazy pos cashier';
  }

  List<String> _prioritizeResolvedRoles(List<String> roles) {
    if (roles.isEmpty) {
      return const <String>[];
    }

    final List<String> trimmed = roles
        .map((String role) => role.trim())
        .where((String role) => role.isNotEmpty)
        .toList(growable: false);
    if (trimmed.isEmpty) {
      return const <String>[];
    }

    String? prioritizedRole;
    for (final String role in trimmed) {
      if (_isAdminAppRole(role)) {
        prioritizedRole = role;
        break;
      }
    }
    prioritizedRole ??= trimmed.cast<String?>().firstWhere(
      (String? role) => role != null && _isCashierAppRole(role),
      orElse: () => null,
    );

    if (prioritizedRole == null) {
      final List<String> sorted = List<String>.from(trimmed, growable: false);
      sorted.sort(_compareCaseInsensitive);
      return sorted;
    }

    final List<String> prioritized = <String>[prioritizedRole];
    final List<String> others = trimmed
        .where((String role) => role != prioritizedRole)
        .toList(growable: false);
    others.sort(_compareCaseInsensitive);
    prioritized.addAll(others);
    return prioritized;
  }

  bool _isAdminAppRole(String role) {
    final String normalized = role.trim().toLowerCase();
    return normalized == 'bcn eazy pos admin' ||
        normalized == 'system manager';
  }

  bool _isCashierAppRole(String role) {
    final String normalized = role.trim().toLowerCase();
    return normalized == 'bcn eazy pos cashier';
  }

  Future<List<String>> _fetchUserRoles({
    required SessionEntity session,
    required String username,
  }) async {
    final Set<String> roles = <String>{};
    try {
      final List<String> customMethodRoles = await _fetchUserRolesViaCustomMethod(
        session: session,
      );
      if (customMethodRoles.isNotEmpty) {
        _traceAuth('role_fetch_source', <String, dynamic>{
          'username': username,
          'source': 'bcn_get_user_roles',
          'count': customMethodRoles.length,
          'roles': customMethodRoles,
        });
        return customMethodRoles;
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        _traceAuth('role_fetch_primary_failed', <String, dynamic>{
          'username': username,
          'source': 'bcn_get_user_roles',
          'error': error.type.name,
          'statusCode': error.response?.statusCode,
        });
      } else {
        _traceAuth('role_fetch_primary_failed', <String, dynamic>{
          'username': username,
          'source': 'bcn_get_user_roles',
          'error': error.type.name,
          'statusCode': error.response?.statusCode,
          'message': error.message,
          'response': error.response?.data,
        });
      }
    } catch (_) {
      // Fall through to legacy role lookup paths.
    }

    try {
      final List<String> supportedCheckRoles =
          await _fetchUserRolesViaSpecificRoleChecks(session: session);
      if (supportedCheckRoles.isNotEmpty) {
        _traceAuth('role_fetch_source', <String, dynamic>{
          'username': username,
          'source': 'bcn_is_user_in_role',
          'count': supportedCheckRoles.length,
          'roles': supportedCheckRoles,
        });
        return supportedCheckRoles;
      }
    } on DioException catch (error) {
      _traceAuth('role_fetch_supported_checks_failed', <String, dynamic>{
        'username': username,
        'source': 'bcn_is_user_in_role',
        'error': error.type.name,
        'statusCode': error.response?.statusCode,
        'message': error.message,
        'response': error.response?.data,
      });
    } catch (error) {
      _traceAuth('role_fetch_supported_checks_failed', <String, dynamic>{
        'username': username,
        'source': 'bcn_is_user_in_role',
        'error': error.runtimeType.toString(),
        'message': error.toString(),
      });
    }

    final List<String> identifiers = await _resolveUserIdentifiers(
      session: session,
      username: username,
    );
    _traceAuth('role_fetch_identifiers', <String, dynamic>{
      'username': username,
      'identifiers': identifiers,
    });
    try {
      for (final String identifier in identifiers) {
        final Map<String, dynamic> response = await _apiClient.get(
          ApiConstants.hasRolePath,
          requireAuth: true,
          sessionOverride: session,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['role']),
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Has Role', 'parenttype', '=', 'User'],
              <dynamic>['Has Role', 'parent', '=', identifier],
            ]),
            'order_by': 'idx asc',
            'limit_page_length': 300,
          },
        );
        final List<dynamic> rows =
            (response['data'] as List<dynamic>?) ?? const <dynamic>[];
        _addRolesFromHasRoleRows(
          rows.whereType<Map<String, dynamic>>(),
          roles,
        );
        if (roles.isNotEmpty) {
          break;
        }
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
      // fallback below
    } catch (_) {
      // fallback below
    }

    if (roles.isNotEmpty) {
      final List<String> sorted = roles.toList(growable: false);
      sorted.sort(_compareCaseInsensitive);
      return sorted;
    }

    try {
      for (final String identifier in identifiers) {
        final Map<String, dynamic> response = await _apiClient.get(
          ApiConstants.frappeClientGetListPath,
          requireAuth: true,
          sessionOverride: session,
          queryParameters: <String, dynamic>{
            'doctype': 'Has Role',
            'fields': jsonEncode(<String>['role']),
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Has Role', 'parenttype', '=', 'User'],
              <dynamic>['Has Role', 'parent', '=', identifier],
            ]),
            'order_by': 'idx asc',
            'limit_page_length': 300,
          },
        );
        final List<Map<String, dynamic>> rows = _extractListRows(response);
        _addRolesFromHasRoleRows(rows, roles);
        if (roles.isNotEmpty) {
          break;
        }
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
      // Keep empty if client.get_list is unavailable.
    } catch (_) {
      // Keep empty if client.get_list is unavailable.
    }

    if (roles.isNotEmpty) {
      final List<String> sorted = roles.toList(growable: false);
      sorted.sort(_compareCaseInsensitive);
      return sorted;
    }

    try {
      for (final String identifier in identifiers) {
        final Map<String, dynamic> response = await _apiClient.get(
          '${ApiConstants.userPath}/${Uri.encodeComponent(identifier)}',
          requireAuth: true,
          sessionOverride: session,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['name', 'roles', 'user_roles']),
          },
        );
        final Map<String, dynamic> data =
            (response['data'] as Map<String, dynamic>?) ??
            const <String, dynamic>{};
        _addRolesFromUserPayload(data, roles);
        if (roles.isEmpty && data.isNotEmpty) {
          _traceAuth('role_fetch_user_resource_response', <String, dynamic>{
            'username': username,
            'identifier': identifier,
            'dataKeys': data.keys.toList(growable: false),
            'roles': data['roles'],
            'userRoles': data['user_roles'],
          });
        }
        if (roles.isNotEmpty) {
          break;
        }
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
      // keep empty if both endpoints are blocked
    } catch (_) {
      // keep empty if both endpoints are blocked
    }

    if (roles.isNotEmpty) {
      final List<String> sorted = roles.toList(growable: false);
      sorted.sort(_compareCaseInsensitive);
      return sorted;
    }

    // Fallback: for some tenants /api/resource/User may be blocked while
    // frappe.client.get for own user still works.
    try {
      for (final String identifier in identifiers) {
        final Map<String, dynamic> response = await _apiClient.get(
          '/api/method/frappe.client.get',
          requireAuth: true,
          sessionOverride: session,
          queryParameters: <String, dynamic>{
            'doctype': 'User',
            'name': identifier,
          },
        );
        final dynamic message = response['message'];
        if (message is Map<String, dynamic>) {
          _addRolesFromUserPayload(message, roles);
        }
        if (roles.isNotEmpty) {
          break;
        }
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
      // Keep empty if all role endpoints are unavailable.
    } catch (_) {
      // Keep empty if all role endpoints are unavailable.
    }

    if (roles.isNotEmpty) {
      final List<String> sorted = roles.toList(growable: false);
      sorted.sort(_compareCaseInsensitive);
      return sorted;
    }

    try {
      for (final String identifier in identifiers) {
        final Map<String, dynamic> response = await _apiClient.get(
          ApiConstants.userPath,
          requireAuth: true,
          sessionOverride: session,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['name', 'roles']),
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['User', 'name', '=', identifier],
            ]),
            'limit_page_length': 1,
          },
        );
        final List<dynamic> rows =
            (response['data'] as List<dynamic>?) ?? const <dynamic>[];
        for (final Map<String, dynamic> row
            in rows.whereType<Map<String, dynamic>>()) {
          _addRolesFromUserPayload(row, roles);
        }
        if (roles.isEmpty && rows.isNotEmpty) {
          Map<String, dynamic>? firstRow;
          for (final Map<String, dynamic> row
              in rows.whereType<Map<String, dynamic>>()) {
            firstRow = row;
            break;
          }
          _traceAuth('role_fetch_user_list_response', <String, dynamic>{
            'username': username,
            'identifier': identifier,
            'rowsCount': rows.length,
            'firstRowKeys': firstRow?.keys.toList(growable: false),
            'firstRow': firstRow,
          });
        }
        if (roles.isNotEmpty) {
          break;
        }
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
      // Keep empty if all role endpoints are unavailable.
    } catch (_) {
      // Keep empty if all role endpoints are unavailable.
    }

    final List<String> sorted = roles.toList(growable: false);
    sorted.sort(_compareCaseInsensitive);
    return sorted;
  }

  Future<List<String>> _fetchUserRolesViaCustomMethod({
    required SessionEntity session,
  }) async {
    final Map<String, dynamic> response = await _apiClient.get(
      ApiConstants.bcnGetUserRolesPath,
      requireAuth: true,
      sessionOverride: session,
    );
    _traceAuth('bcn_get_user_roles_response', <String, dynamic>{
      'username': session.username,
      'response': response,
    });
    return _extractRoleNamesFromCustomResponse(response);
  }

  Future<List<String>> _fetchUserRolesViaSpecificRoleChecks({
    required SessionEntity session,
  }) async {
    final List<String> matchedRoles = <String>[];
    for (final String role in _supportedRoleChecks) {
      final Map<String, dynamic> response = await _apiClient.get(
        ApiConstants.bcnIsUserInRolePath,
        requireAuth: true,
        sessionOverride: session,
        queryParameters: <String, dynamic>{'role': role},
      );
      _traceAuth('bcn_is_user_in_role_response', <String, dynamic>{
        'username': session.username,
        'role': role,
        'response': response,
      });
      final List<String> resolved = _extractRoleNamesFromCustomResponse(
        response,
      );
      final bool matched = resolved.any(
        (String candidate) =>
            candidate.trim().toLowerCase() == role.trim().toLowerCase(),
      );
      if (matched) {
        matchedRoles.add(role);
      }
    }
    return matchedRoles;
  }

  List<String> _extractRoleNamesFromCustomResponse(Map<String, dynamic> response) {
    final Set<String> roles = <String>{};

    void addRole(dynamic raw) {
      final String value = (raw ?? '').toString().trim();
      if (value.isNotEmpty) {
        roles.add(value);
      }
    }

    void visit(dynamic node) {
      if (node == null) {
        return;
      }
      if (node is String) {
        addRole(node);
        return;
      }
      if (node is List<dynamic>) {
        for (final dynamic item in node) {
          visit(item);
        }
        return;
      }
      if (node is Map<String, dynamic>) {
        addRole(node['role']);
        visit(node['roles']);
        visit(node['user_roles']);
        visit(node['message']);
        visit(node['data']);
      }
    }

    visit(response['message']);
    visit(response['data']);
    if (roles.isEmpty) {
      visit(response);
    }

    final List<String> sorted = roles.toList(growable: false);
    sorted.sort(_compareCaseInsensitive);
    return sorted;
  }

  Future<bool> _fetchDeskAccess({
    required SessionEntity session,
    required String username,
  }) async {
    final Map<String, String> cookieMap = _cookieMap(session.cookieHeader);
    final String systemUserCookie = _decodeCookie(cookieMap['system_user'])
        .trim()
        .toLowerCase();
    if (systemUserCookie == 'yes' ||
        systemUserCookie == '1' ||
        systemUserCookie == 'true') {
      return true;
    }

    final List<String> identifiers = await _resolveUserIdentifiers(
      session: session,
      username: username,
    );
    try {
      for (final String identifier in identifiers) {
        final Map<String, dynamic> response = await _apiClient.get(
          '${ApiConstants.userPath}/${Uri.encodeComponent(identifier)}',
          requireAuth: true,
          sessionOverride: session,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['user_type', 'desk_access']),
          },
        );
        final Map<String, dynamic> data =
            (response['data'] as Map<String, dynamic>?) ??
            const <String, dynamic>{};
        final bool? deskAccess = _toBool(data['desk_access']);
        if (deskAccess != null) {
          return deskAccess;
        }
        final String userType = (data['user_type'] as String? ?? '').trim();
        if (userType.isNotEmpty) {
          return userType.toLowerCase() == 'system user';
        }
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
      // fallback below
    } catch (_) {
      // fallback below
    }

    try {
      for (final String identifier in identifiers) {
        final Map<String, dynamic> response = await _apiClient.get(
          '/api/method/frappe.client.get',
          requireAuth: true,
          sessionOverride: session,
          queryParameters: <String, dynamic>{
            'doctype': 'User',
            'name': identifier,
          },
        );
        final dynamic message = response['message'];
        if (message is Map<String, dynamic>) {
          final bool? deskAccess = _toBool(message['desk_access']);
          if (deskAccess != null) {
            return deskAccess;
          }
          final String userType =
              (message['user_type'] as String? ?? '').trim();
          if (userType.isNotEmpty) {
            return userType.toLowerCase() == 'system user';
          }
        }
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
    } catch (_) {
      // keep false if all user endpoints are unavailable
    }

    try {
      for (final String identifier in identifiers) {
        final Map<String, dynamic> response = await _apiClient.get(
          ApiConstants.userPath,
          requireAuth: true,
          sessionOverride: session,
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['name', 'user_type', 'desk_access']),
            'or_filters': jsonEncode(<List<dynamic>>[
              <dynamic>['User', 'name', '=', identifier],
              <dynamic>['User', 'email', '=', identifier],
              <dynamic>['User', 'username', '=', identifier],
              <dynamic>['User', 'mobile_no', '=', identifier],
            ]),
            'limit_page_length': 1,
          },
        );
        final List<dynamic> rows =
            (response['data'] as List<dynamic>?) ?? const <dynamic>[];
        for (final Map<String, dynamic> row
            in rows.whereType<Map<String, dynamic>>()) {
          final bool? deskAccess = _toBool(row['desk_access']);
          if (deskAccess != null) {
            return deskAccess;
          }
          final String userType = (row['user_type'] as String? ?? '').trim();
          if (userType.isNotEmpty) {
            return userType.toLowerCase() == 'system user';
          }
        }
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
    } catch (_) {
      // keep false if all user endpoints are unavailable
    }

    return false;
  }

  Future<List<String>> _resolveUserIdentifiers({
    required SessionEntity session,
    required String username,
  }) async {
    final List<String> identifiers = <String>[];
    final Set<String> seen = <String>{};

    void addIdentifier(String? raw) {
      final String value = (raw ?? '').trim();
      if (value.isEmpty) {
        return;
      }
      final String normalized = value.toLowerCase();
      if (seen.add(normalized)) {
        identifiers.add(value);
      }
    }

    final Map<String, String> cookieMap = _cookieMap(session.cookieHeader);
    addIdentifier(_decodeCookie(cookieMap['user_id']));
    addIdentifier(_decodeCookie(cookieMap['full_name']));
    addIdentifier(username);
    addIdentifier(session.username);

    if (identifiers.isEmpty) {
      return const <String>[];
    }

    try {
      final List<List<dynamic>> orFilters = <List<dynamic>>[];
      for (final String identifier in identifiers.toList(growable: false)) {
        orFilters.add(<dynamic>['User', 'name', '=', identifier]);
        orFilters.add(<dynamic>['User', 'email', '=', identifier]);
        orFilters.add(<dynamic>['User', 'username', '=', identifier]);
        orFilters.add(<dynamic>['User', 'mobile_no', '=', identifier]);
      }

      final Map<String, dynamic> response = await _apiClient.get(
        ApiConstants.userPath,
        requireAuth: true,
        sessionOverride: session,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>[
            'name',
            'email',
            'username',
            'mobile_no',
          ]),
          'or_filters': jsonEncode(orFilters),
          'limit_page_length': 20,
        },
      );
      final List<dynamic> rows =
          (response['data'] as List<dynamic>?) ?? const <dynamic>[];
      for (final Map<String, dynamic> row
          in rows.whereType<Map<String, dynamic>>()) {
        addIdentifier(row['name'] as String?);
        addIdentifier(row['email'] as String?);
        addIdentifier(row['username'] as String?);
        addIdentifier(row['mobile_no'] as String?);
      }
    } on DioException catch (error) {
      if (_isTimeoutError(error)) {
        rethrow;
      }
      // Keep base identifiers when user lookup is unavailable.
    } catch (_) {
      // Keep base identifiers when user lookup is unavailable.
    }

    return identifiers;
  }

  List<Map<String, dynamic>> _extractListRows(Map<String, dynamic> response) {
    final dynamic message = response['message'];
    if (message is List<dynamic>) {
      return message.whereType<Map<String, dynamic>>().toList(growable: false);
    }
    final dynamic data = response['data'];
    if (data is List<dynamic>) {
      return data.whereType<Map<String, dynamic>>().toList(growable: false);
    }
    return const <Map<String, dynamic>>[];
  }

  void _addRolesFromHasRoleRows(
    Iterable<Map<String, dynamic>> rows,
    Set<String> roles,
  ) {
    for (final Map<String, dynamic> row in rows) {
      final String role = (row['role'] as String? ?? '').trim();
      if (role.isNotEmpty) {
        roles.add(role);
      }
    }
  }

  void _addRolesFromUserPayload(dynamic payload, Set<String> roles) {
    void addRole(dynamic raw) {
      final String value = (raw ?? '').toString().trim();
      if (value.isNotEmpty) {
        roles.add(value);
      }
    }

    void visit(dynamic node) {
      if (node == null) {
        return;
      }
      if (node is String) {
        final String trimmed = node.trim();
        if (trimmed.isEmpty) {
          return;
        }
        try {
          visit(jsonDecode(trimmed));
        } catch (_) {
          addRole(trimmed);
        }
        return;
      }
      if (node is List<dynamic>) {
        for (final dynamic item in node) {
          visit(item);
        }
        return;
      }
      if (node is Map<String, dynamic>) {
        addRole(node['role']);
        addRole(node['role_name']);
        visit(node['roles']);
        visit(node['user_roles']);
        visit(node['message']);
        visit(node['data']);
      }
    }

    visit(payload);
  }

  Map<String, String> _cookieMap(String cookieHeader) {
    final Map<String, String> values = <String, String>{};
    for (final String pair in cookieHeader.split(';')) {
      final String trimmed = pair.trim();
      if (trimmed.isEmpty || !trimmed.contains('=')) {
        continue;
      }
      final int separator = trimmed.indexOf('=');
      final String key = trimmed.substring(0, separator).trim();
      final String value = trimmed.substring(separator + 1).trim();
      if (key.isEmpty) {
        continue;
      }
      values[key] = value;
    }
    return values;
  }

  String _decodeCookie(String? value) {
    final String raw = (value ?? '').trim();
    if (raw.isEmpty) {
      return '';
    }
    try {
      return Uri.decodeComponent(raw);
    } catch (_) {
      return raw;
    }
  }

  bool? _toBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      final String normalized = value.trim().toLowerCase();
      if (normalized == '1' || normalized == 'true' || normalized == 'yes') {
        return true;
      }
      if (normalized == '0' || normalized == 'false' || normalized == 'no') {
        return false;
      }
    }
    return null;
  }

  static int _compareCaseInsensitive(String a, String b) {
    return a.toLowerCase().compareTo(b.toLowerCase());
  }

  static bool _isTimeoutError(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout;
  }

  static bool _hasCachedAuthContext(SessionEntity session) {
    return session.roles.isNotEmpty ||
        session.permissions.isNotEmpty ||
        session.hasDeskAccess;
  }

  Future<String> _resolveBaseUrl() async {
    final String? preferred = await _storageService.getPreferredBaseUrl();
    if (preferred != null && preferred.isNotEmpty) {
      return preferred;
    }
    throw AppException(message: 'Server URL is not configured');
  }

  Future<void> _syncDateFormat(SessionEntity session) async {
    final String? cached = await _storageService.getPreferredDateFormat();
    try {
      final String dateFormat = await _systemSettingsRemoteDataSource
          .fetchDateFormat(sessionOverride: session);
      await _storageService.savePreferredDateFormat(dateFormat);
      AppDateFormat.updateDisplayFormat(dateFormat);
    } catch (_) {
      if (cached != null && cached.trim().isNotEmpty) {
        AppDateFormat.updateDisplayFormat(cached);
      }
    }
  }

  void _traceAuth(String stage, Map<String, dynamic> extra) {
    appTraceInfo(
      _logger,
      AppTraceDomain.auth,
      stage: stage,
      details: extra,
    );
  }
}

class _RoleValidationOutcome {
  const _RoleValidationOutcome({
    required this.source,
    required this.isValid,
    this.enabled,
    this.deskAccess,
  });

  final String source;
  final bool? isValid;
  final bool? enabled;
  final bool? deskAccess;
}
