# `bcn_get_user_roles` Server Fix

This mobile app expects a site endpoint at:

```text
/api/method/bcn_get_user_roles
```

If the endpoint is missing, login can fail even when the user has the correct
BCN POS roles, because the app cannot reliably read role assignments from the
`User` resource on every tenant.

## Recommended Fastest Fix: Frappe Server Script

Create a new **Server Script** on the site with:

- Script Type: `API`
- API Method: `bcn_get_user_roles`
- Allow Guest: `No`

Use this script body:

```python
import frappe


@frappe.whitelist()
def bcn_get_user_roles():
    user = frappe.session.user

    if not user or user == "Guest":
        return []

    roles = frappe.get_all(
        "Has Role",
        filters={
            "parenttype": "User",
            "parent": user,
        },
        pluck="role",
        order_by="idx asc",
    )

    excluded = {"All", "Guest"}
    return [role for role in roles if role and role not in excluded]
```

Expected response examples:

```json
{
  "message": ["BCN Eazy POS Admin"]
}
```

```json
{
  "message": ["BCN Eazy POS Cashier"]
}
```

## Optional Hardening

If you want the endpoint to return only the app-supported roles:

```python
import frappe


@frappe.whitelist()
def bcn_get_user_roles():
    user = frappe.session.user

    if not user or user == "Guest":
        return []

    supported = {
        "BCN Eazy POS Admin",
        "BCN Eazy POS Cashier",
        "System Manager",
    }

    roles = frappe.get_all(
        "Has Role",
        filters={
            "parenttype": "User",
            "parent": user,
        },
        pluck="role",
        order_by="idx asc",
    )

    return [role for role in roles if role in supported]
```

## If Server Script Is Disabled

If the site does not allow Server Scripts, add a whitelisted Python method in
the custom Frappe app instead.

Example:

```python
import frappe


@frappe.whitelist()
def bcn_get_user_roles():
    user = frappe.session.user

    if not user or user == "Guest":
        return []

    roles = frappe.get_all(
        "Has Role",
        filters={
            "parenttype": "User",
            "parent": user,
        },
        pluck="role",
        order_by="idx asc",
    )

    excluded = {"All", "Guest"}
    return [role for role in roles if role and role not in excluded]
```

Then expose it at the expected path:

```text
/api/method/bcn_get_user_roles
```

## Quick Verification

After creating the endpoint, log in to the site in a browser and open:

```text
https://<your-site>/api/method/bcn_get_user_roles
```

The response should include one of:

- `BCN Eazy POS Admin`
- `BCN Eazy POS Cashier`
- `System Manager`

If the response is empty, the user does not currently have an app-supported
role assignment on that site.
