import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/app/router/app_router.dart';
import 'package:frappe_mobile_item_app/app/navigation/role_navigation_policy.dart';
import 'package:frappe_mobile_item_app/core/permissions/app_permission_resolver.dart';
import 'package:frappe_mobile_item_app/core/permissions/permission_flags.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/state/auth_state.dart';

import '../../test_helpers/session_test_fixtures.dart';

void main() {
  group('resolveSalesInvoiceCreateRedirect', () {
    test('redirects default create sales invoice route to POS', () {
      final redirect = resolveSalesInvoiceCreateRedirect(
        null,
        posPath: '/pos',
      );

      expect(redirect, '/pos');
    });

    test('keeps amend sales invoice route on form page', () {
      final redirect = resolveSalesInvoiceCreateRedirect(
        <String, String>{'amendedFromInvoiceId': 'ACC-SINV-0001'},
        posPath: '/pos',
      );

      expect(redirect, isNull);
    });

    test('keeps return sales invoice route on form page', () {
      final redirect = resolveSalesInvoiceCreateRedirect(
        <String, String>{'returnAgainstInvoiceId': 'ACC-SINV-0001'},
        posPath: '/pos',
      );

      expect(redirect, isNull);
    });
  });

  group('resolveAppRedirect', () {
    test('redirects to setup when no preferred base URL exists', () async {
      String? unauthenticatedMessage;

      final redirect = await resolveAppRedirect(
        authState: const AuthState(status: AuthStatus.unauthenticated),
        location: '/items',
        getPreferredBaseUrl: () async => null,
        getStoredSession: () async => null,
        firstAllowedHome: RoleNavigationPolicy.firstAllowedHome,
        canAccessLocation: AppPermissionResolver.canAccessLocation,
        setUnauthenticated: ({String? message}) {
          unauthenticatedMessage = message;
        },
      );

      expect(redirect, '/setup');
      expect(unauthenticatedMessage, isNull);
    });

    test('redirects authenticated cashier away from login to POS', () async {
      final session = buildSession(
        roles: const <String>['BCN Eazy POS Cashier'],
      );

      final redirect = await resolveAppRedirect(
        authState: AuthState(
          status: AuthStatus.authenticated,
          session: session,
        ),
        location: '/login',
        getPreferredBaseUrl: () async => session.baseUrl,
        getStoredSession: () async => session,
        firstAllowedHome: RoleNavigationPolicy.firstAllowedHome,
        canAccessLocation: AppPermissionResolver.canAccessLocation,
        setUnauthenticated: ({String? message}) {},
      );

      expect(redirect, '/pos');
    });

    test('redirects authenticated users with item access away from login to items', () async {
      final session = buildSession(
        roles: const <String>['BCN Eazy POS Admin'],
      );

      final redirect = await resolveAppRedirect(
        authState: AuthState(
          status: AuthStatus.authenticated,
          session: session,
        ),
        location: '/login',
        getPreferredBaseUrl: () async => session.baseUrl,
        getStoredSession: () async => session,
        firstAllowedHome: RoleNavigationPolicy.firstAllowedHome,
        canAccessLocation: AppPermissionResolver.canAccessLocation,
        setUnauthenticated: ({String? message}) {},
      );

      expect(redirect, '/items');
    });

    test('allows unauthenticated access to login with email link screen', () async {
      final redirect = await resolveAppRedirect(
        authState: const AuthState(status: AuthStatus.unauthenticated),
        location: '/login-email-link',
        getPreferredBaseUrl: () async => 'https://erp.example.com',
        getStoredSession: () async => null,
        firstAllowedHome: RoleNavigationPolicy.firstAllowedHome,
        canAccessLocation: AppPermissionResolver.canAccessLocation,
        setUnauthenticated: ({String? message}) {},
      );

      expect(redirect, isNull);
    });

    test('redirects blocked authenticated route to first allowed home', () async {
      final session = buildSession(
        roles: const <String>['BCN Eazy POS Cashier'],
      );

      final redirect = await resolveAppRedirect(
        authState: AuthState(
          status: AuthStatus.authenticated,
          session: session,
        ),
        location: '/brands',
        getPreferredBaseUrl: () async => session.baseUrl,
        getStoredSession: () async => session,
        firstAllowedHome: RoleNavigationPolicy.firstAllowedHome,
        canAccessLocation: AppPermissionResolver.canAccessLocation,
        setUnauthenticated: ({String? message}) {},
      );

      expect(redirect, '/pos');
    });

    test('redirects authenticated users without create access away from POP', () async {
      final session = buildSession(
        roles: const <String>['Purchase Viewer'],
        permissions: const <String, PermissionFlags>{
          'purchase_invoices': readOnlyPermission,
        },
      );

      final redirect = await resolveAppRedirect(
        authState: AuthState(
          status: AuthStatus.authenticated,
          session: session,
        ),
        location: '/pop',
        getPreferredBaseUrl: () async => session.baseUrl,
        getStoredSession: () async => session,
        firstAllowedHome: RoleNavigationPolicy.firstAllowedHome,
        canAccessLocation: AppPermissionResolver.canAccessLocation,
        setUnauthenticated: ({String? message}) {},
      );

      expect(redirect, RoleNavigationPolicy.firstAllowedHome(session));
    });

    test('redirects unauthenticated users to login when setup is complete', () async {
      final redirect = await resolveAppRedirect(
        authState: const AuthState(status: AuthStatus.unauthenticated),
        location: '/items',
        getPreferredBaseUrl: () async => 'https://erp.example.com',
        getStoredSession: () async => null,
        firstAllowedHome: RoleNavigationPolicy.firstAllowedHome,
        canAccessLocation: AppPermissionResolver.canAccessLocation,
        setUnauthenticated: ({String? message}) {},
      );

      expect(redirect, '/login');
    });

    test('expires session when authenticated state has no resolvable session', () async {
      String? unauthenticatedMessage;

      final redirect = await resolveAppRedirect(
        authState: const AuthState(status: AuthStatus.authenticated),
        location: '/items',
        getPreferredBaseUrl: () async => 'https://erp.example.com',
        getStoredSession: () async => null,
        firstAllowedHome: RoleNavigationPolicy.firstAllowedHome,
        canAccessLocation: AppPermissionResolver.canAccessLocation,
        setUnauthenticated: ({String? message}) {
          unauthenticatedMessage = message;
        },
      );

      expect(redirect, '/login');
      expect(unauthenticatedMessage, 'Session expired. Please log in again.');
    });
  });
}
