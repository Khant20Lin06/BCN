import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/app/navigation/role_navigation_policy.dart';
import 'package:frappe_mobile_item_app/core/permissions/permission_flags.dart';

import '../../../test_helpers/session_test_fixtures.dart';

void main() {
  group('RoleNavigationPolicy', () {
    test('users with item access land on items first', () {
      final session = buildSession(roles: const <String>['BCN Eazy POS Admin']);

      expect(RoleNavigationPolicy.firstAllowedHome(session), '/items');
    });

    test('system manager lands on items first like admin', () {
      final session = buildSession(roles: const <String>['System Manager']);

      expect(RoleNavigationPolicy.firstAllowedHome(session), '/items');
    });

    test('cashier first allowed home is POS', () {
      final session = buildSession(
        roles: const <String>['BCN Eazy POS Cashier'],
      );

      expect(RoleNavigationPolicy.firstAllowedHome(session), '/pos');
    });

    test(
      'falls back to first readable non-POS module when POS is not allowed',
      () {
        final session = buildSession(
          roles: const <String>['Customer Support'],
          permissions: const <String, PermissionFlags>{
            'customers': readOnlyPermission,
          },
        );

        expect(RoleNavigationPolicy.firstAllowedHome(session), '/customers');
      },
    );

    test('falls back to batches when it is the first readable module', () {
      final session = buildSession(
        roles: const <String>['Batch Viewer'],
        permissions: const <String, PermissionFlags>{
          'batches': readOnlyPermission,
        },
      );

      expect(RoleNavigationPolicy.firstAllowedHome(session), '/batches');
    });

    test('cashier visible shell tabs follow cashier policy order', () {
      final session = buildSession(
        roles: const <String>['BCN Eazy POS Cashier'],
      );

      final visibleTabs = RoleNavigationPolicy.visibleShellTabs(session);

      expect(visibleTabs.map((item) => item.label).toList(), <String>[
        'POS',
        'Customers',
        'Territory',
        'Stock',
        'Expenses',
      ]);
    });

    test(
      'cashier expenses shell tab opens create route and stays selected for list route',
      () {
        final session = buildSession(
          roles: const <String>['BCN Eazy POS Cashier'],
        );

        final expensesTab = RoleNavigationPolicy.visibleShellTabs(
          session,
        ).firstWhere((item) => item.label == 'Expenses');

        expect(expensesTab.routePath, '/expenses');
        expect(expensesTab.matches('/expense-entries'), isTrue);
      },
    );

    test(
      'admin drawer items include Items, POS, Theme Studio, and reports',
      () {
        final session = buildSession(
          roles: const <String>['BCN Eazy POS Admin'],
        );

        final visibleItems = RoleNavigationPolicy.visibleDrawerItems(session);
        final labels = visibleItems.map((item) => item.label).toList();

        expect(labels.first, 'Items');
        expect(labels, contains('Batches'));
        expect(labels, contains('POS'));
        expect(labels, contains('Sale Order'));
        expect(labels, contains('Theme Studio'));
        expect(labels, contains('Available Batch Report'));
        expect(labels, contains('BCN Payment Ledger'));
        expect(labels, contains('BCN Sales Analysis by Qty'));
        expect(labels, contains('BCN Sales Summary V2'));
      },
    );

    test('browser mapping uses username for profile route', () {
      final browserPath = RoleNavigationPolicy.browserPathForLocation(
        '/profile',
        'alice@example.com',
      );

      expect(browserPath, '/app/user/alice%40example.com');
    });

    test('browser mapping sends batch route to batch list doctype', () {
      final browserPath = RoleNavigationPolicy.browserPathForLocation(
        '/batches',
        'alice@example.com',
      );

      expect(browserPath, '/app/batch');
    });

    test('POP drawer item follows purchase invoice create permission', () {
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

      final readOnlyLabels = RoleNavigationPolicy.visibleDrawerItems(
        readOnlySession,
      ).map((item) => item.label).toList();
      final createLabels = RoleNavigationPolicy.visibleDrawerItems(
        createSession,
      ).map((item) => item.label).toList();

      expect(readOnlyLabels, isNot(contains('POP')));
      expect(createLabels, contains('POP'));
    });

    test('browser mapping sends POP route to new purchase invoice form', () {
      final browserPath = RoleNavigationPolicy.browserPathForLocation(
        '/pop',
        'alice@example.com',
      );

      expect(browserPath, '/app/purchase-invoice/new-purchase-invoice-1');
    });
  });
}
