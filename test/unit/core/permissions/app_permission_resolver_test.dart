import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/permissions/app_permission_resolver.dart';
import 'package:frappe_mobile_item_app/core/permissions/permission_flags.dart';

import '../../../test_helpers/session_test_fixtures.dart';

void main() {
  group('AppPermissionResolver', () {
    test('cashier can open POS but cannot access brands route', () {
      final session = buildSession(
        roles: const <String>['BCN Eazy POS Cashier'],
      );

      expect(AppPermissionResolver.canOpenPos(session), isTrue);
      expect(AppPermissionResolver.canAccessLocation(session, '/pos'), isTrue);
      expect(AppPermissionResolver.canAccessLocation(session, '/brands'), isFalse);
    });

    test('read access to items is enough to open POS for non-cashier users', () {
      final session = buildSession(
        roles: const <String>['Stock User'],
        permissions: const <String, PermissionFlags>{
          'items': readOnlyPermission,
        },
      );

      expect(AppPermissionResolver.canOpenPos(session), isTrue);
    });

    test('stock balance permissions are trimmed to read/select/report only', () {
      final session = buildSession(
        roles: const <String>['Stock Manager'],
        permissions: const <String, PermissionFlags>{
          'stock_balances': PermissionFlags.full,
        },
      );

      final flags = AppPermissionResolver.permissionForModule(
        session,
        AppModule.stockBalances,
      );

      expect(flags.read, isTrue);
      expect(flags.select, isTrue);
      expect(flags.report, isTrue);
      expect(flags.create, isFalse);
      expect(flags.write, isFalse);
      expect(flags.delete, isFalse);
    });

    test('route access distinguishes create and write sales invoice paths', () {
      final session = buildSession(
        roles: const <String>['Invoice Viewer'],
        permissions: const <String, PermissionFlags>{
          'sales_invoices': readOnlyPermission,
        },
      );

      expect(
        AppPermissionResolver.canAccessLocation(session, '/sales-invoices'),
        isTrue,
      );
      expect(
        AppPermissionResolver.canAccessLocation(session, '/sales-invoices/new'),
        isFalse,
      );
      expect(
        AppPermissionResolver.canAccessLocation(session, '/sales-invoices/SINV-1/edit'),
        isFalse,
      );
    });

    test('route access distinguishes create and write batch paths', () {
      final session = buildSession(
        roles: const <String>['Stock Viewer'],
        permissions: const <String, PermissionFlags>{
          'batches': readOnlyPermission,
        },
      );

      expect(AppPermissionResolver.canAccessLocation(session, '/batches'), isTrue);
      expect(
        AppPermissionResolver.canAccessLocation(session, '/batches/new'),
        isFalse,
      );
      expect(
        AppPermissionResolver.canAccessLocation(session, '/batches/BATCH-1/edit'),
        isFalse,
      );
    });

    test('expenses edit route falls back to read-only access checks', () {
      final session = buildSession(
        roles: const <String>['BCN Eazy POS Cashier'],
      );

      expect(
        AppPermissionResolver.canAccessLocation(session, '/expense-entries'),
        isTrue,
      );
      expect(
        AppPermissionResolver.canAccessLocation(session, '/expenses/EXP-1/edit'),
        isTrue,
      );
    });

    test('cashier can submit expense entries', () {
      final session = buildSession(
        roles: const <String>['BCN Eazy POS Cashier'],
      );

      expect(
        AppPermissionResolver.can(
          session,
          AppModule.expenseEntries,
          PermissionAction.submit,
        ),
        isTrue,
      );
    });

    test('administrator is not treated as admin anymore', () {
      final session = buildSession(
        roles: const <String>['Administrator'],
      );

      expect(AppPermissionResolver.isAdmin(session), isFalse);
      expect(AppPermissionResolver.isCashier(session), isFalse);
    });

    test('account manager is not treated as admin', () {
      final session = buildSession(
        roles: const <String>['Account Manager'],
      );

      expect(AppPermissionResolver.isAdmin(session), isFalse);
      expect(AppPermissionResolver.isCashier(session), isFalse);
    });

    test('system manager is treated as admin', () {
      final session = buildSession(
        roles: const <String>['System Manager'],
      );

      expect(AppPermissionResolver.isAdmin(session), isTrue);
      expect(AppPermissionResolver.isCashier(session), isFalse);
      expect(AppPermissionResolver.canOpenPos(session), isTrue);
    });

    test('POP routes require purchase invoice create permission', () {
      final readOnlySession = buildSession(
        roles: const <String>['Purchase Viewer'],
        permissions: const <String, PermissionFlags>{
          'purchase_invoices': readOnlyPermission,
        },
      );
      final createSession = buildSession(
        roles: const <String>['Purchase User'],
        permissions: const <String, PermissionFlags>{
          'purchase_invoices': PermissionFlags(
            select: true,
            read: true,
            create: true,
          ),
        },
      );

      expect(AppPermissionResolver.canAccessLocation(readOnlySession, '/pop'), isFalse);
      expect(
        AppPermissionResolver.canAccessLocation(readOnlySession, '/pop/cart'),
        isFalse,
      );
      expect(AppPermissionResolver.canAccessLocation(createSession, '/pop'), isTrue);
      expect(
        AppPermissionResolver.canAccessLocation(createSession, '/pop/cart'),
        isTrue,
      );
    });
  });
}
