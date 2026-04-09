import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:frappe_mobile_item_app/core/constants/api_constants.dart';
import 'package:frappe_mobile_item_app/core/error/app_exception.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/settings/system_settings_remote_ds.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';
import 'package:frappe_mobile_item_app/features/auth/data/datasources/auth_remote_ds.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/session_entity.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

class _MockSecureStorageService extends Mock implements SecureStorageService {}

void main() {
  late _MockFrappeApiClient apiClient;
  late _MockSecureStorageService storageService;
  late AuthRemoteDataSource dataSource;

  const SessionEntity session = SessionEntity(
    baseUrl: 'https://example.com',
    username: 'tester@example.com',
    cookieHeader: 'sid=abc; user_id=tester%40example.com',
  );

  setUpAll(() {
    registerFallbackValue(session);
  });

  setUp(() {
    SystemSettingsRemoteDataSource.clearRuntimeCache();
    apiClient = _MockFrappeApiClient();
    storageService = _MockSecureStorageService();
    dataSource = AuthRemoteDataSource(
      apiClient,
      storageService,
      logger: Talker(),
    );

    when(() => storageService.getPreferredDateFormat()).thenAnswer((_) async => null);
    when(
      () => storageService.savePreferredDateFormat(any()),
    ).thenAnswer((_) async {});

    when(
      () => apiClient.get(
        ApiConstants.loggedUserPath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'message': 'tester@example.com'});

    when(
      () => apiClient.get(
        '/api/method/frappe.client.get_single_value',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'message': 'yyyy-mm-dd'});

    when(
      () => apiClient.get(
        ApiConstants.userPath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'data': <dynamic>[]});

    when(
      () => apiClient.get(
        '${ApiConstants.userPath}/tester%40example.com',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'data': <String, dynamic>{'desk_access': 1},
      },
    );

    when(
      () => apiClient.get(
        ApiConstants.posProfilePath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'data': <dynamic>[]});

    when(
      () => apiClient.get(
        '/api/method/frappe.client.get',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((Invocation invocation) async {
      final Map<String, dynamic> query =
          invocation.namedArguments[#queryParameters] as Map<String, dynamic>? ??
          <String, dynamic>{};
      if (query['doctype'] == 'Role') {
        return <String, dynamic>{
          'message': <String, dynamic>{'disabled': 0, 'desk_access': 1},
        };
      }
      return <String, dynamic>{'message': <String, dynamic>{}};
    });
  });

  test('refreshSession uses bcn_get_user_roles as primary source', () async {
    when(
      () => apiClient.get(
        ApiConstants.bcnGetUserRolesPath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'message': <dynamic>['BCN Eazy POS Admin'],
      },
    );

    final SessionEntity refreshed = await dataSource.refreshSession(session);

    expect(refreshed.roles, contains('BCN Eazy POS Admin'));
    expect(refreshed.roles, isNot(contains('Account Manager')));
    verifyNever(
      () => apiClient.get(
        ApiConstants.hasRolePath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    );
  });

  test('refreshSession falls back to legacy role lookup when custom endpoint is unavailable', () async {
    when(
      () => apiClient.get(
        ApiConstants.bcnGetUserRolesPath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenThrow(AppException(message: 'Not found', statusCode: 404));

    when(
      () => apiClient.get(
        ApiConstants.hasRolePath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'data': <dynamic>[
          <String, dynamic>{'role': 'BCN Eazy POS Cashier'},
        ],
      },
    );

    final SessionEntity refreshed = await dataSource.refreshSession(session);

    expect(refreshed.roles, contains('BCN Eazy POS Cashier'));
    verify(
      () => apiClient.get(
        ApiConstants.hasRolePath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).called(1);
  });

  test('refreshSession falls back to user payload roles when Has Role lookups are unavailable', () async {
    when(
      () => apiClient.get(
        ApiConstants.bcnGetUserRolesPath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenThrow(AppException(message: 'Not found', statusCode: 404));

    when(
      () => apiClient.get(
        ApiConstants.hasRolePath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'data': <dynamic>[]});

    when(
      () => apiClient.get(
        ApiConstants.frappeClientGetListPath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer((_) async => <String, dynamic>{'message': <dynamic>[]});

    when(
      () => apiClient.get(
        '${ApiConstants.userPath}/tester%40example.com',
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'data': <String, dynamic>{
          'desk_access': 1,
          'roles': '[{"role":"BCN Eazy POS Admin"}]',
        },
      },
    );

    final SessionEntity refreshed = await dataSource.refreshSession(session);

    expect(refreshed.roles, contains('BCN Eazy POS Admin'));
    verifyNever(
      () => apiClient.get(
        ApiConstants.bcnIsUserInRolePath,
        queryParameters: any(named: 'queryParameters'),
        sessionOverride: any(named: 'sessionOverride'),
        requireAuth: any(named: 'requireAuth'),
        baseUrlOverride: any(named: 'baseUrlOverride'),
        connectTimeout: any(named: 'connectTimeout'),
        receiveTimeout: any(named: 'receiveTimeout'),
      ),
    );
  });
}
