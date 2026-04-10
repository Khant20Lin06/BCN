# `bcn_purchase_invoice_pay` Server Method Skeleton

This mobile app expects a site endpoint at:

```text
/api/method/bcn_purchase_invoice_pay
```

The app currently sends this JSON payload:

```json
{
  "purchase_invoice": "ACC-PINV-2026-00125",
  "posting_date": "2026-04-10",
  "mode_of_payment": "Cash",
  "cash_bank_account": "1610 - Employee Advances - BT",
  "paid_amount": 28000000
}
```

If the method is missing, the app shows an error like:

```text
Failed to get method for command bcn_purchase_invoice_pay
```

## Recommended Frappe Python Method

Add a whitelisted Python method in your custom Frappe app and expose it as:

```text
/api/method/bcn_purchase_invoice_pay
```

Example skeleton:

```python
import frappe
from frappe import _
from frappe.utils import flt, getdate


@frappe.whitelist()
def bcn_purchase_invoice_pay(
    purchase_invoice=None,
    posting_date=None,
    mode_of_payment=None,
    cash_bank_account=None,
    paid_amount=None,
):
    payload = frappe.request.get_json(silent=True) or {}

    purchase_invoice = (purchase_invoice or payload.get("purchase_invoice") or "").strip()
    posting_date = posting_date or payload.get("posting_date")
    mode_of_payment = (mode_of_payment or payload.get("mode_of_payment") or "").strip()
    cash_bank_account = (
        cash_bank_account or payload.get("cash_bank_account") or ""
    ).strip()
    paid_amount = flt(paid_amount or payload.get("paid_amount"))

    if not purchase_invoice:
        frappe.throw(_("Purchase Invoice is required."))
    if not posting_date:
        frappe.throw(_("Posting date is required."))
    if not mode_of_payment:
        frappe.throw(_("Mode of Payment is required."))
    if not cash_bank_account:
        frappe.throw(_("Cash/Bank Account is required."))
    if paid_amount <= 0:
        frappe.throw(_("Paid amount must be greater than zero."))

    invoice = frappe.get_doc("Purchase Invoice", purchase_invoice)

    if invoice.docstatus != 1:
        frappe.throw(_("Purchase Invoice must be submitted before payment."))
    invoice_status = (getattr(invoice, "status", "") or "").strip().lower()
    if invoice_status == "cancelled":
        frappe.throw(_("Cancelled Purchase Invoice cannot be paid."))
    if getattr(invoice, "is_return", 0):
        frappe.throw(_("Return Purchase Invoice cannot be paid with this action."))

    outstanding_amount = flt(getattr(invoice, "outstanding_amount", 0))
    if outstanding_amount <= 0:
        frappe.throw(_("This Purchase Invoice has no outstanding amount."))

    allocated_amount = min(paid_amount, outstanding_amount)
    company = invoice.company
    company_currency = frappe.get_cached_value("Company", company, "default_currency")
    payable_account = (
        getattr(invoice, "credit_to", None)
        or getattr(invoice, "payable_account", None)
        or _get_default_company_payable_account(company)
    )

    if not payable_account:
        frappe.throw(
            _("Could not resolve the payable account for this Purchase Invoice.")
        )

    payment_entry = frappe.get_doc(
        {
            "doctype": "Payment Entry",
            "payment_type": "Pay",
            "company": company,
            "posting_date": getdate(posting_date),
            "mode_of_payment": mode_of_payment,
            "party_type": "Supplier",
            "party": invoice.supplier,
            "party_name": getattr(invoice, "supplier_name", None) or invoice.supplier,
            "paid_from": cash_bank_account,
            "paid_to": payable_account,
            "paid_amount": paid_amount,
            "received_amount": paid_amount,
            "source_exchange_rate": 1,
            "target_exchange_rate": 1,
            "reference_no": f"APP-{invoice.name}",
            "reference_date": getdate(posting_date),
            "references": [
                {
                    "reference_doctype": "Purchase Invoice",
                    "reference_name": invoice.name,
                    "bill_no": getattr(invoice, "bill_no", None),
                    "due_date": getattr(invoice, "due_date", None),
                    "total_amount": flt(getattr(invoice, "grand_total", 0)),
                    "outstanding_amount": outstanding_amount,
                    "allocated_amount": allocated_amount,
                }
            ],
        }
    )

    payment_entry.insert(ignore_permissions=False)
    payment_entry.submit()

    refreshed_invoice = frappe.get_doc("Purchase Invoice", invoice.name)
    refreshed_outstanding = flt(getattr(refreshed_invoice, "outstanding_amount", 0))

    return {
        "payment_entry": payment_entry.name,
        "purchase_invoice": refreshed_invoice.name,
        "status": getattr(refreshed_invoice, "status", ""),
        "paid_amount": paid_amount,
        "allocated_amount": allocated_amount,
        "outstanding_amount": refreshed_outstanding,
        "message": _("Payment created successfully."),
        "currency": company_currency,
    }


def _get_default_company_payable_account(company):
    return (
        frappe.get_cached_value("Company", company, "default_payable_account")
        or frappe.get_cached_value("Company", company, "default_cash_account")
        or frappe.get_cached_value("Company", company, "default_bank_account")
    )
```

## Notes

- `paid_from` is the cash/bank account selected in the app.
- `paid_to` should resolve to the invoice payable account.
- `allocated_amount` should not be greater than `outstanding_amount`.
- If you need bank-transfer-specific validation, require a real `reference_no`
  instead of the placeholder `APP-<invoice>`.

## Safer Production Hardening

Before using this in production, consider adding:

- permission checks for the current user
- validation that `cash_bank_account` belongs to the same company
- mode-of-payment default account resolution
- multi-currency handling
- duplicate payment protection
- partial-payment rules if your finance team needs stricter control

## Expected Success Response

```json
{
  "message": {
    "payment_entry": "ACC-PAY-2026-00002",
    "purchase_invoice": "ACC-PINV-2026-00125",
    "status": "Paid",
    "paid_amount": 28000000,
    "allocated_amount": 28000000,
    "outstanding_amount": 0,
    "message": "Payment created successfully.",
    "currency": "MMK"
  }
}
```

## Quick Verification

After deploying the method:

1. Log in to the site in a browser.
2. Trigger payment from the mobile app.
3. Confirm the site creates a new `Payment Entry`.
4. Confirm the linked `Purchase Invoice` status changes to `Paid` or
   `Partly Paid`.
