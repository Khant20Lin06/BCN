import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/permissions/permission_flags.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/session_entity.dart';

class _MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late _MockFlutterSecureStorage storage;
  late SecureStorageService service;

  setUp(() {
    storage = _MockFlutterSecureStorage();
    service = SecureStorageService(storage);
  });

  group('SecureStorageService', () {
    test('saveSession normalizes the base URL and stores preferred base URL', () async {
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
          aOptions: any(named: 'aOptions'),
          iOptions: any(named: 'iOptions'),
          lOptions: any(named: 'lOptions'),
          mOptions: any(named: 'mOptions'),
          wOptions: any(named: 'wOptions'),
        ),
      ).thenAnswer((_) async {});

      const SessionEntity session = SessionEntity(
        baseUrl: 'https://example.com/\n',
        username: 'cashier@example.com',
        cookieHeader: 'sid=123',
        roles: <String>['Cashier'],
        permissions: <String, PermissionFlags>{'Sales Invoice': PermissionFlags.full},
        hasDeskAccess: true,
      );

      await service.saveSession(session);

      verify(
        () => storage.write(
          key: 'session_payload',
          value: any(
            named: 'value',
            that: contains('"baseUrl":"https://example.com"'),
          ),
          aOptions: any(named: 'aOptions'),
          iOptions: any(named: 'iOptions'),
          lOptions: any(named: 'lOptions'),
          mOptions: any(named: 'mOptions'),
          wOptions: any(named: 'wOptions'),
        ),
      ).called(1);
      verify(
        () => storage.write(
          key: 'preferred_base_url',
          value: 'https://example.com',
          aOptions: any(named: 'aOptions'),
          iOptions: any(named: 'iOptions'),
          lOptions: any(named: 'lOptions'),
          mOptions: any(named: 'mOptions'),
          wOptions: any(named: 'wOptions'),
        ),
      ).called(1);
    });

    test('getSession returns null and clears unreadable values on decrypt failure', () async {
      when(
        () => storage.read(
          key: 'session_payload',
          aOptions: any(named: 'aOptions'),
          iOptions: any(named: 'iOptions'),
          lOptions: any(named: 'lOptions'),
          mOptions: any(named: 'mOptions'),
          wOptions: any(named: 'wOptions'),
        ),
      ).thenThrow(
        PlatformException(
          code: 'BAD_DECRYPT',
          message: 'Unable to decrypt stored session.',
        ),
      );
      when(
        () => storage.delete(
          key: 'session_payload',
          aOptions: any(named: 'aOptions'),
          iOptions: any(named: 'iOptions'),
          lOptions: any(named: 'lOptions'),
          mOptions: any(named: 'mOptions'),
          wOptions: any(named: 'wOptions'),
        ),
      ).thenAnswer((_) async {});

      final SessionEntity? result = await service.getSession();

      expect(result, isNull);
      verify(
        () => storage.delete(
          key: 'session_payload',
          aOptions: any(named: 'aOptions'),
          iOptions: any(named: 'iOptions'),
          lOptions: any(named: 'lOptions'),
          mOptions: any(named: 'mOptions'),
          wOptions: any(named: 'wOptions'),
        ),
      ).called(1);
    });

    test('getThemeCustomization returns null and clears malformed JSON values', () async {
      when(
        () => storage.read(
          key: 'theme_customization',
          aOptions: any(named: 'aOptions'),
          iOptions: any(named: 'iOptions'),
          lOptions: any(named: 'lOptions'),
          mOptions: any(named: 'mOptions'),
          wOptions: any(named: 'wOptions'),
        ),
      ).thenAnswer((_) async => '{broken-json');
      when(
        () => storage.delete(
          key: 'theme_customization',
          aOptions: any(named: 'aOptions'),
          iOptions: any(named: 'iOptions'),
          lOptions: any(named: 'lOptions'),
          mOptions: any(named: 'mOptions'),
          wOptions: any(named: 'wOptions'),
        ),
      ).thenAnswer((_) async {});

      final result = await service.getThemeCustomization();

      expect(result, isNull);
      verify(
        () => storage.delete(
          key: 'theme_customization',
          aOptions: any(named: 'aOptions'),
          iOptions: any(named: 'iOptions'),
          lOptions: any(named: 'lOptions'),
          mOptions: any(named: 'mOptions'),
          wOptions: any(named: 'wOptions'),
        ),
      ).called(1);
    });

    test('getPreferredAvailableBatchFilters returns decoded map', () async {
      when(
        () => storage.read(
          key: 'preferred_available_batch_filters',
          aOptions: any(named: 'aOptions'),
          iOptions: any(named: 'iOptions'),
          lOptions: any(named: 'lOptions'),
          mOptions: any(named: 'mOptions'),
          wOptions: any(named: 'wOptions'),
        ),
      ).thenAnswer((_) async => '{"company":"BCN Trading","date":"2026-03-28"}');

      final Map<String, dynamic>? filters = await service.getPreferredAvailableBatchFilters();

      expect(filters, isNotNull);
      expect(filters!['company'], 'BCN Trading');
      expect(filters['date'], '2026-03-28');
    });
  });
}
