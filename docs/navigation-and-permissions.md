# Navigation and Permissions

This document explains how the app decides:

- where a user lands after login
- which routes are allowed
- which drawer items and shell tabs are visible
- how in-app locations map to browser/ERPNext locations

## Source of Truth

- Router: [app_router.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/app/router/app_router.dart)
- Navigation config: [app_navigation_config.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/app/navigation/app_navigation_config.dart)
- Navigation policy: [role_navigation_policy.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/app/navigation/role_navigation_policy.dart)
- Permission resolver: [app_permission_resolver.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/core/permissions/app_permission_resolver.dart)

## Flow

1. `GoRouter` starts at `/auth-gate`.
2. If no base URL is configured, user is redirected to `/setup`.
3. If auth is still restoring, user stays at `/auth-gate`.
4. If authenticated, the router restores session and checks route access.
5. If the user is trying to open a disallowed route, they are redirected to `RoleNavigationPolicy.firstAllowedHome(session)`.

## First Allowed Home

`RoleNavigationPolicy.firstAllowedHome(session)` decides the post-login landing route.

Priority:

1. POS if `canOpenPos(session)` is true
2. Cashier-friendly fallbacks for cashier users
3. The first readable module for non-cashier users
4. `/profile` as final fallback

## POS Access

`AppPermissionResolver.canOpenPos(session)` currently allows POS when one of these is true:

- user is a cashier
- user can read `items`
- user can read `salesInvoices`

That means route access can be open even when server-side data permissions are still incomplete. When POS opens but data is missing, server doctype permissions or POS profile setup should be checked.

## Cashier vs Admin Behavior

`AppPermissionResolver` has two important layers:

1. mapped permissions coming from session permissions
2. role-based fallback permissions for known roles

For cashier users, app-side access is intentionally narrower than admin. Navigation policy also uses a cashier-specific shell tab and drawer configuration.

## Drawer and Bottom Nav

Both are built from `RoleNavigationPolicy`:

- `visibleShellTabs(session)`
- `visibleDrawerItems(session)`

This keeps the shell and drawer consistent. If a module should be added or removed for a role, update policy/config instead of editing individual widgets first.

## Browser Mapping

`browserPathForLocation(location, username)` maps app routes back to browser/ERPNext paths for modules that need deep linking or open-in-browser behavior.

Special handling already exists for:

- `/profile`
- `/expenses`
- list/detail/edit/new paths

## Maintenance Rules

- Add new routes in `app_router.dart`
- Add new labels/paths/icons in `app_navigation_config.dart`
- Add visibility logic in `role_navigation_policy.dart`
- Add route access logic in `app_permission_resolver.dart`

Do not spread route authorization rules across pages. Keep them centralized.
