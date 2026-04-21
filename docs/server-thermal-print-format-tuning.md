# Server Thermal Print Format Tuning

This note is for tuning Frappe/ERPNext server print formats so the thermal output matches the browser preview more closely.

## Why the current output looks wrong

The current server formats were built with desktop/browser preview in mind. On a thermal printer:

- horizontal spacing becomes too wide
- item name and price columns drift apart
- the receipt becomes too tall
- Myanmar text becomes harder to read if the server font stack is weak

If you want the printed result to look close to the server preview, the clean fix is:

1. create a dedicated thermal print format
2. keep the layout narrow and compact
3. use a Myanmar-capable font stack
4. avoid A4-style spacing, margins, and wide tables

## Recommended format strategy

Do not reuse:

- `Sales Invoice Print`
- `Sales Auditing Voucher`
- `POS SI V3`

for 58 mm thermal printing.

Instead create a dedicated server print format such as:

- `POS Receipt 58`
- `POS Receipt 80`

Then set the app to use that format.

## CSS to use for 58 mm thermal format

Paste this into the print format CSS or inside a `<style>` block in the HTML print format.

```html
<style>
  @page {
    size: 58mm auto;
    margin: 2mm;
  }

  body {
    margin: 0;
    padding: 0;
    color: #000;
    font-size: 10px;
    line-height: 1.2;
    font-family: "Noto Sans Myanmar", "Pyidaungsu", "Myanmar Text", sans-serif;
  }

  .print-format {
    width: 54mm;
    min-width: 54mm;
    max-width: 54mm;
    padding: 0;
    margin: 0 auto;
    color: #000;
    font-size: 10px;
    line-height: 1.2;
    font-family: "Noto Sans Myanmar", "Pyidaungsu", "Myanmar Text", sans-serif;
  }

  .receipt-title {
    text-align: center;
    font-size: 15px;
    font-weight: 700;
    margin: 0 0 2px 0;
  }

  .receipt-subtitle {
    text-align: center;
    font-size: 10px;
    margin: 0 0 6px 0;
  }

  .meta-table,
  .item-table,
  .total-table {
    width: 100%;
    border-collapse: collapse;
    table-layout: fixed;
  }

  .meta-table td {
    padding: 1px 0;
    vertical-align: top;
    word-break: break-word;
  }

  .meta-label {
    width: 26%;
    white-space: nowrap;
  }

  .meta-sep {
    width: 4%;
    text-align: center;
  }

  .meta-value {
    width: 70%;
    text-align: right;
    word-break: break-word;
  }

  .divider {
    border-top: 1px dashed #000;
    margin: 6px 0;
  }

  .item-table th,
  .item-table td {
    padding: 2px 0;
    vertical-align: top;
    word-break: break-word;
  }

  .item-table th {
    font-weight: 700;
    border-bottom: 1px dashed #000;
  }

  .col-qty {
    width: 10%;
    text-align: left;
  }

  .col-item {
    width: 48%;
    text-align: left;
  }

  .col-rate {
    width: 18%;
    text-align: right;
  }

  .col-amount {
    width: 24%;
    text-align: right;
  }

  .total-table td {
    padding: 2px 0;
  }

  .total-label {
    width: 60%;
    text-align: left;
  }

  .total-value {
    width: 40%;
    text-align: right;
  }

  .grand-total {
    font-size: 12px;
    font-weight: 700;
  }

  .footer-note {
    margin-top: 8px;
    text-align: center;
    font-size: 10px;
  }

  .no-wrap {
    white-space: nowrap;
  }
</style>
```

## Layout rules

Use these rules in the thermal format:

- keep everything inside one narrow wrapper
- do not use wide bootstrap rows/columns for the item table
- do not use large left/right padding
- do not use shaded headers or heavy borders
- do not use logo blocks unless the logo is very small
- do not print extra accounting rows on thermal receipts
- keep item columns fixed and narrow

## HTML structure to follow

Use a simple structure like this:

```html
<div class="print-format">
  <div class="receipt-title">{{ doc.company }}</div>
  <div class="receipt-subtitle">{{ doc.name }}</div>

  <table class="meta-table">
    <tr>
      <td class="meta-label">Invoice</td>
      <td class="meta-sep">:</td>
      <td class="meta-value">{{ doc.name }}</td>
    </tr>
    <tr>
      <td class="meta-label">Date</td>
      <td class="meta-sep">:</td>
      <td class="meta-value">{{ doc.posting_date }}</td>
    </tr>
    <tr>
      <td class="meta-label">Cashier</td>
      <td class="meta-sep">:</td>
      <td class="meta-value">{{ doc.owner or "" }}</td>
    </tr>
    <tr>
      <td class="meta-label">Customer</td>
      <td class="meta-sep">:</td>
      <td class="meta-value">{{ doc.customer_name or doc.customer }}</td>
    </tr>
  </table>

  <div class="divider"></div>

  <table class="item-table">
    <thead>
      <tr>
        <th class="col-qty">Qty</th>
        <th class="col-item">Item Name</th>
        <th class="col-rate">Price</th>
        <th class="col-amount">Amount</th>
      </tr>
    </thead>
    <tbody>
      {% for row in doc.items %}
      <tr>
        <td class="col-qty">{{ row.qty }}</td>
        <td class="col-item">{{ row.item_name or row.item_code }}</td>
        <td class="col-rate">{{ row.rate }}</td>
        <td class="col-amount">{{ row.amount }}</td>
      </tr>
      {% endfor %}
    </tbody>
  </table>

  <div class="divider"></div>

  <table class="total-table">
    <tr>
      <td class="total-label">Total</td>
      <td class="total-value">{{ doc.grand_total }}</td>
    </tr>
    <tr>
      <td class="total-label">Discount</td>
      <td class="total-value">{{ doc.discount_amount or 0 }}</td>
    </tr>
    <tr>
      <td class="total-label">Cash</td>
      <td class="total-value">{{ doc.paid_amount or 0 }}</td>
    </tr>
    <tr class="grand-total">
      <td class="total-label">Change</td>
      <td class="total-value">{{ doc.change_amount or 0 }}</td>
    </tr>
  </table>

  <div class="divider"></div>
  <div class="footer-note">Thank You!</div>
</div>
```

## Important field choice

If the user wants item names, use:

```jinja
{{ row.item_name or row.item_code }}
```

Do not use only:

```jinja
{{ row.item_code }}
```

That is one reason the thermal output can look different from the expected receipt.

## Specific tuning for the current issue

If the printed receipt is too tall:

- reduce `line-height` from `1.2` to `1.1`
- reduce `padding` in table cells
- remove extra blank `<br>` lines
- remove large `margin-top` / `margin-bottom`

If item name and price are too far apart:

- increase `.col-item` width
- reduce `.col-rate` width
- reduce wrapper width padding
- avoid nested columns inside the item row

Recommended 58 mm item widths:

- qty: `10%`
- item: `48%`
- rate: `18%`
- amount: `24%`

If Myanmar text is not clear:

- use `Noto Sans Myanmar` or `Pyidaungsu`
- avoid very thin font weights
- keep body font size at `10px` or `11px`
- keep header at `14px` to `15px`

## 80 mm variant

For 80 mm printers use:

```css
@page { size: 80mm auto; margin: 3mm; }
.print-format { width: 72mm; min-width: 72mm; max-width: 72mm; }
body, .print-format { font-size: 11px; }
.receipt-title { font-size: 18px; }
```

## Recommended rollout

1. Create `POS Receipt 58` on the server
2. Paste the CSS above
3. Paste a compact thermal HTML structure
4. Use `item_name or item_code`
5. Test on real 58 mm printer
6. If 80 mm is also needed, clone it as `POS Receipt 80`

## Practical note

If the goal is:

- browser preview and thermal print should look very close

then the server format must be thermal-first.

If you continue using a desktop-style format, app-side scaling can only improve it partially.
