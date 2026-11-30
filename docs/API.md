# API reference

Base path: `/api/v1`. Responses use JSON. Protected requests send `Authorization: Bearer <token>` and `Accept: application/json`.

## Health

`GET /health` is public and checks that Laravel and its configured database respond. It returns `200` with `data.status=ok` and `data.database=ok`, or `503` with `data.status=degraded` and `data.database=unavailable`. It does not return connection details or secrets.

## Authentication

### `POST /login`

```json
{
  "email": "admin@rajsilver.local",
  "password": "ChangeMe-RS-2026!",
  "device_name": "Raj Silver Android"
}
```

Returns `data.token` and `data.user`. Tokens are returned once and are stored by the Flutter client in platform secure storage.

### `GET /me`

Returns the signed-in user's id, name, email, phone, roles, and effective permission slugs.

### `POST /logout`

Revokes the current Sanctum token.

### `POST /change-password`

Requires `current_password`, `password`, and `password_confirmation`. The current password must match, the new password must be at least 12 characters, and the confirmation must match. Other API tokens for the account are revoked; the current session remains active.

## Users, roles, and permissions

### Users

`GET /users` requires `users.view` or `users.manage` and supports `q`, `status=active|inactive`, `role_id`, `sort_by=name|email|created_at|is_active`, `sort_order`, `page`, and `per_page` (maximum 100). List/detail responses include active state, assigned roles, effective permission slugs, and the linked employee identity when present. Password hashes and reset tokens are never returned.

`POST /users` requires `users.manage`. It accepts a name, unique email, optional phone, a password of at least 12 characters plus confirmation, one or more `role_ids`, optional `employee_id`, and optional `is_active`. `PUT /users/{id}` applies partial updates with the same validation; a password is optional and, when set by an administrator, revokes the account's other sessions. A linked employee can be changed or unlinked by sending `employee_id` or `employee_id: null`. An employee can be linked to at most one account. Assigning a role that grants user/role/settings administration, finance, salary, or inventory rate access also requires `roles.manage`.

`DELETE /users/{id}` archives an account, revokes its tokens, and unlinks its employee record. The current administrator cannot deactivate or archive their own account, and the service rejects changes that would leave no active account with `roles.manage`.

### Roles and permission catalog

`GET /roles` returns roles, their permissions, and assigned-user counts. It requires `roles.view`, `roles.manage`, or `users.manage` so account and role administrators can select roles. `GET /permissions` returns the permission catalog sorted by its `module` field and requires `roles.view` or `roles.manage`.

`POST /roles` accepts a unique `name`, immutable-after-creation `slug`, optional description, and `permission_ids`. `PUT /roles/{id}` updates the name, description, and full permission assignment; the slug cannot be changed. Role writes and deletion require `roles.manage`. The administrator role cannot be deleted and must retain both `users.manage` and `roles.manage`; roles assigned to users cannot be deleted until those users are reassigned. At least one active account must retain role-management access.

The Flutter Settings screen exposes paginated user search, create/edit/archive, role assignment, account activation, and employee account information. The role screen supports role creation/editing and permission assignment by module. The API enforces all operations independently of the Flutter controls.

## Business profile and application preferences

`GET /settings/business-profile` requires `settings.view` or `settings.manage` and returns the business name, legal name, contact, tax ID, address, and location. Unset fields use safe defaults and do not require database seed records. `PUT /settings/business-profile` requires `settings.manage`, validates the full profile, and writes changed fields in a transaction. The Settings screen provides read, edit, loading, and validation states.

`GET /settings/preferences` and `PUT /settings/preferences` are scoped to the authenticated account. Users can choose `theme_mode=system|light|dark` and `compact_mode=true|false`; Flutter applies these preferences to the app theme and visual density after loading them at sign-in. Preferences are stored separately per user and do not grant access to business settings.

### `POST /forgot-password`

Accepts `email`. Returns the same `202` response whether or not that email is registered. Local development uses the `log` mail transport; inspect the Laravel log for the reset link.

### `POST /reset-password`

Accepts `email`, `token`, `password`, and `password_confirmation`. Passwords must have at least 12 characters. Successful reset revokes all tokens for the account.

The Flutter sign-in screen opens a reset flow that requests the email link and accepts its token and replacement password. The email link also opens a server-hosted reset form. Local development uses the `log` mail transport, so the link is written to `backend/storage/logs/laravel.log`; production must configure a real mail transport.

## Audit logs

`GET /audit-logs` requires `audit_logs.view`, seeded for the administrator only. It paginates successful authenticated `POST`, `PUT`, `PATCH`, and `DELETE` API mutations and accepts `q`, `actor_id`, `event`, `http_method`, `from`, `to`, `page`, and `per_page`. Records contain the actor, route/action, response status, subject type/id, request metadata, and sanitized input fields. Password, token, secret, authorization, and API-key fields are redacted. Audit rows are append-only; deleting an account preserves its records with a null actor reference.

## Inventory

### `GET /dashboard`

Returns inventory item count, low-stock count, on-hand net weight, open production job count, and completed production jobs in the current month. The response adds active employee count for `employees.view`, pending leave count for `leaves.approve`, finance totals for `finance.view`, the authenticated user's unread notification count for `notifications.view`, and up to five merged recent transactions. The feed includes stock movements for `inventory.view`, invoices for `bills.view`, received purchases for `purchases.view`, and customer receipts, supplier payments, or expenses for their corresponding source permissions. Money values are fixed two-decimal strings and weights are fixed three-decimal strings. Users without a source view permission do not receive that source's entries. Financial totals are omitted entirely without `finance.view`. Values come from MySQL; no live market silver rate is fetched or displayed.

All inventory operations require an authenticated user with the matching permission.

### `GET /inventory`

Query parameters: `q`, `category_id`, `low_stock`, `sort_by`, `sort_order`, `page`, `per_page`. Sorting is limited to `name`, `sku`, `quantity_on_hand`, `net_weight_on_hand_g`, and `created_at`; page size is at most 100.

Each item includes a nullable category, SKU, material type, purity, unit, per-item gross/net weights, quantity and total net weight on hand, reorder level, low-stock flag, purchase/sale rate, making charge, and wastage percent. Decimal values are serialized as decimal strings.

### `GET /inventory/categories`

Returns active categories, optionally filtered with `q`.

### `POST /inventory/categories`, `PUT /inventory/categories/{id}`, and `DELETE /inventory/categories/{id}`

Category changes require `inventory.categories.manage`. Create and update accept `name` and an optional URL-safe `slug` and `description`. Delete archives the category only when it has no active inventory items; otherwise the API returns `409` and asks the caller to reassign items first. Inventory and stock movement rates are returned only to users with `inventory.rates.view`, `inventory.rates.manage`, or `finance.view`; changing rate fields requires `inventory.rates.manage`.

Flutter's Inventory tab includes a permission-gated category manager for create, rename, and archive actions, with a confirmation before archive and visible server errors when a category still has active items. The item form also supports creating and selecting a category inline.

### `POST /inventory`

Creates an item and optionally records its opening stock in one database transaction.

```json
{
  "category_id": 1,
  "sku": "RS-RAW-001",
  "name": "Fine silver grain",
  "material_type": "Silver",
  "purity_percent": "99.900",
  "unit": "g",
  "gross_weight_g": null,
  "net_weight_g": null,
  "reorder_level": "250.000",
  "purchase_rate": "95.00",
  "sale_rate": "101.00",
  "making_charge": "0.00",
  "wastage_percent": "0.000",
  "opening_quantity": "500.000",
  "opening_net_weight_g": "500.000"
}
```

`category_id`, purity, rates, and per-item weights may be null when they do not apply. `sku`, `name`, and `unit` are required. The server stores amounts and quantities in decimal columns; it does not use binary floating-point fields.

### `GET /inventory/{id}` and `PUT /inventory/{id}`

Fetches or updates item details. `PUT` updates descriptive/rate fields and does not overwrite stock balances.

### `DELETE /inventory/{id}`

Soft deletes the item. Its movement history is retained.

### `GET /inventory/{id}/transactions`

Returns a paginated stock history with actor, movement type, quantity/weight deltas, rate, notes, reference, and timestamp.

### `POST /inventory/{id}/adjustments`

Accepts signed decimal changes. Negative values issue stock; the service locks the inventory row and rejects a resulting negative quantity or net weight. Each accepted change and the balance update commit together.

```json
{
  "quantity_delta": "-2.000",
  "net_weight_delta_g": "-15.500",
  "unit_rate": "98.25",
  "reference_code": "JOB-402",
  "notes": "Material issued to production"
}
```

At least one delta must be non-zero. A reason is required.

## Permissions included in the development seed

`admin` receives every seeded permission. Other seeded roles receive narrower sets. Inventory permissions include `inventory.view`, `inventory.create`, `inventory.update`, `inventory.delete`, `inventory.adjust`, `inventory.categories.manage`, `inventory.rates.view`, and `inventory.rates.manage`. Laravel policies and permission middleware enforce route access and sensitive rate fields; Flutter receives effective permissions and gates navigation and rate controls.

## Customers and suppliers

Both directories provide paginated `GET`, create `POST`, detail `GET`, update `PUT`, and soft archive `DELETE` routes at `/customers` and `/suppliers`. List requests support `q`, `sort_by=name|created_at`, `sort_order=asc|desc`, `page`, and `per_page` (maximum 100). Customer lists can also filter on `customer_type=retail|wholesale|other`.

Customer records contain contact, company, tax ID, address, notes, and customer type. Supplier records contain the same contact and address fields without a customer type. Names are required; optional email addresses are validated. The Flutter directory screens use these APIs and gate create, edit, and archive controls by permission.

`GET /customers/{id}/account` returns invoice totals and outstanding balance only when the caller also has `bills.view`; order counts are included only with `sales_orders.view`. `GET /customers/{id}/history?type=orders|bills|payments` returns paginated transaction records and requires `sales_orders.view` for orders or `bills.view` for invoices and payments.

`GET /suppliers/{id}/account` returns purchase totals, recorded payments, and outstanding supplier balance only with `purchases.view`. `GET /suppliers/{id}/history?type=purchases|payments` returns the corresponding paginated history with the same permission. History endpoints accept `page` and `per_page` (maximum 100). The Flutter party details screens show contact details, permitted account summaries, and selectable, paginated transaction histories.

## Employees and attendance

`GET /employees` supports `q`, `employment_status`, `department`, `sort_by`, `sort_order`, `page`, and `per_page` (maximum 100). Employee CRUD uses `employees.view`, `employees.create`, `employees.update`, and `employees.delete`; delete archives the record. Salary values are decimal strings and are omitted from resource responses unless the caller has `employees.salary.view`. Any write to salary amount or pay frequency, including clearing the amount, requires `employees.salary.manage`; the seeded administrator has it, while the manager role does not.

`GET /attendance` accepts `date`, `from`, `to`, `employee_id`, `status`, `page`, and `per_page`. `POST /attendance` creates or updates one record for the unique `(employee_id, attendance_date)` key, with status `present`, `late`, `absent`, `half_day`, or `leave`. Attendance edits require `attendance.manage`. The workforce screen loads employee and attendance records from these APIs and does not seed sample attendance in memory.

Employee create/update payloads include `employee_code`, `name`, and optional contact, job, department, employment status, join date, salary, emergency contact, address, and notes fields. Salary is stored as `DECIMAL(14,2)`; no floating-point calculation is used. Salary fields are omitted from responses without `employees.salary.view`, and changes to salary amount or frequency require `employees.salary.manage`.

Attendance payload example:

```json
{
  "employee_id": 12,
  "attendance_date": "2026-11-26",
  "status": "present",
  "check_in_at": "09:05",
  "check_out_at": null,
  "notes": null
}
```

## Leave requests

`GET /leaves` accepts `status`, `employee_id`, `from`, `to`, `page`, and `per_page`. Users with `leaves.approve` can view and filter all requests; other users see requests for their linked employee profile. `POST /leaves` accepts a leave type (`annual`, `sick`, `personal`, `unpaid`, or `other`), inclusive start/end dates, and a reason. A regular employee can only submit for their linked profile; reviewers may submit on behalf of a selected employee. Overlapping pending or approved date ranges for an employee are rejected. `PUT /leaves/{id}` changes a request while it remains pending. `POST /leaves/{id}/approve` and `/reject` only transition pending requests; rejecting requires a reviewer reason. The Flutter leave screen fetches records, submits and edits requests, and sends approval or rejection decisions to these routes.

The employee account must be linked to an employee row (`employees.user_id`) for a non-reviewer to submit and view personal leave. User administration accepts an optional `employee_id` when assigning or editing an account; the API prevents one employee from being linked to multiple accounts. Leave duration displayed by Flutter is inclusive calendar days; no weekend or holiday policy is applied.

## Production jobs

`GET /production/jobs` supports search (`q`), status, priority, due-date range, sort, and pagination. Create/update payloads include a unique job number, product name, finished inventory item, target quantity and net weight, priority, notes, optional employee IDs, and optional ordered stage names. Job details, assignments, material lines, stage states, and status history are returned by the API.

The status flow is `planned → in_progress → quality_check → completed`, with cancellation allowed from each open state. Jobs with stages cannot enter quality check until every stage is complete. While production is active, a completed stage can be reopened for rework; return the job from quality check to production before changing stages. Completion uses `POST /production/jobs/{id}/complete` with actual output quantity, weight, and wastage. It requires allocated and recorded consumed material, and finished net weight plus wastage cannot exceed the recorded consumed net weight. Only pending jobs without material allocations can be archived.

`POST /production/jobs/{id}/materials` issues positive requested quantity/weight from inventory. Laravel locks the job and item, rejects negative stock, and records a `production_issue` stock transaction. Repeated allocations of the same item accumulate on its job material line. `POST /production/jobs/{id}/materials/{line}/consumption` records cumulative consumed values; they cannot decrease or exceed issued stock. Completing or cancelling a job returns unconsumed material through `production_return` movements. Completion adds finished quantity and weight through a `production_output` movement. These movements and job state changes commit in database transactions, so a failure cannot leave stock and job records out of sync.

The Flutter production screen loads jobs, assignments, stages, and materials from these APIs. It supports job create/edit/archive, employee assignment, stage setup and transitions, material issue/use, job status changes, cancellation, and completion. The dashboard production counts are database-derived. Production output does not calculate a metal rate or financial value.

## Notifications

`GET /notifications` returns only the authenticated user's non-dismissed notifications. It accepts `status=all|unread|read`, optional `type`, and `page`/`per_page` pagination (maximum 100). Each record includes its type, message, optional in-app `action_url`, read flag, creation time, and creator summary.

`POST /notifications` requires `notifications.manage` and creates a row for a selected `user_id`; `title`, `message`, and `user_id` are required. Types are `info`, `success`, `warning`, `error`, `leave`, `inventory`, `production`, and `finance`. Regular users cannot create or redirect notifications for other accounts.

`POST /notifications/{id}/read` marks one owned notification read, and `POST /notifications/read-all` marks all visible unread rows read. `DELETE /notifications/{id}` dismisses one owned notification from the user's list. `DELETE /notifications/read` permanently clears that user's read notifications. A record belonging to a different user returns 404. All list and state-changing routes require `notifications.view`, except creation, which requires `notifications.manage`.

The Flutter notification screen supports all/unread/read filters, pagination, refresh, mark-one/all-read, dismiss, and clear-read confirmation. Leave submissions create in-app notifications for active users with both `leaves.approve` and `notifications.view`; an approval or rejection notifies the linked employee account when it is active and has `notifications.view`. Inventory stock crossing from above to at or below a positive reorder level notifies active users with both `inventory.view` and `notifications.view`; continued low-stock movements do not repeat the alert until stock is replenished above the threshold. Linked active employees with notification access receive alerts when assigned to a production job, when its status changes, and when a stage is blocked or completed. Users with `notifications.manage` can also create notifications manually.

## Reports

`GET /reports/{type}` requires `reports.view`, `from`, and `to` (inclusive calendar dates; the end date must not precede the start date); it supports pagination with a maximum page size of 100. Types are `inventory`, `production`, `sales`, `purchases`, `customers`, `suppliers`, `employees`, and `financial`. Each response includes period summary metrics, rows, and pagination metadata. Access also requires the related module permission; customer reports require customer and bill access, supplier reports require supplier and purchase access, and financial reports require `finance.view`. Employee reports contain attendance counts but never salary values.

The Flutter Reports screen filters by report type and date range, renders live database summaries and paginated rows, and shows loading, empty, and error states. Export CSV and Export PDF fetch all pages (up to 10,000 rows) and export the full date-filtered report. PDF includes the period summary and each report row. Invoice details can also export a formatted PDF with silver weights and line totals. Android saves files in Downloads/Raj Silver Industries (Android 10+) or the app-specific Documents folder (older versions). iOS generates PDFs in Dart and opens the system share sheet for PDFs and CSVs. File exports are client/platform workflows, not API endpoints.

## Purchases and supplier payments

`GET /purchases` supports search by purchase number/supplier, payment status (`status` filter), order status (`order_status=draft|ordered|received|cancelled`), supplier, date range, sorting, and pagination. `POST /purchases` accepts supplier, date, inventory lines, discount, tax, and notes. `order_status=draft` saves a purchase order without changing stock; omitting `order_status` preserves the earlier direct-receipt behavior and records the goods as received immediately. Direct receipt requires `purchases.receive`. Each line includes quantity, net weight, purchase rate per gram, and optional gross weight and making charge. When gross weight is supplied it cannot be less than net weight; an unknown gross weight is stored as `null`, not zero. The server calculates line and document totals with MySQL decimal arithmetic using the same formula as sales bills.

`POST /purchases/{id}/order` requires `purchases.update` and transitions a draft to ordered. `POST /purchases/{id}/receive` requires `purchases.receive`, transitions an ordered purchase to received, and increments inventory by its full order quantities/weights, recording `purchase_receipt` movements in the same database transaction. The current workflow receives a purchase order in full; partial deliveries are not recorded. Supplier payments and payable balances are available only after receipt. Editing is limited to draft orders and unpaid received purchases; for a received purchase the service reverses old movements before applying changed lines, and the transaction rolls back if those goods have since been consumed or sold. `DELETE /purchases/{id}` cancels an unpaid draft/ordered purchase without stock changes or voids an unpaid receipt and records `purchase_return` movements. `POST /purchases/{id}/payments` records a supplier payment, rejects orders that are not received or amounts above the remaining balance, and updates the payment state under a row lock. The API keeps the legacy `status` field and also returns `payment_status` (`not_due`, `unpaid`, `partial`, `paid`, or `void`). Purchase details include separate order and payment statuses, supplier, line items, payments, and a database-calculated `balance_due` that is zero before receipt. Dashboard/finance payables, supplier account balances, and purchase/financial report totals include received purchases only. The Flutter purchase screen provides draft order creation, placement, receipt confirmation, separate order/payment filters, payment history, partial payment entry, and cancellation/void confirmation.

## Sales orders

`GET /sales-orders` supports search by order number/customer, status (`draft`, `confirmed`, `invoiced`, `cancelled`), customer, order date range, sorting, and pagination. `POST /sales-orders` creates a draft; `PUT /sales-orders/{id}` edits drafts only; `DELETE /sales-orders/{id}` soft archives a draft. Order lines snapshot item name, SKU, quantity, net weight, optional gross weight, rate, optional making charge, and the server-calculated line total. When gross weight is supplied it cannot be less than net weight; an unknown gross weight is stored as `null`, not zero. Document totals use the same decimal calculation service as invoices.

`POST /sales-orders/{id}/confirm` transitions a draft to confirmed. `POST /sales-orders/{id}/cancel` cancels a draft or confirmed order. `POST /sales-orders/{id}/invoice` accepts a unique `bill_number`, `billed_at`, and optional `due_date`; only a confirmed, uninvoiced order can be invoiced. The order and invoice creation run in one transaction. Invoicing creates the sales bill, records customer payment balance, and deducts inventory through the stock ledger. Draft creation, edits, confirmation, and cancellation do not reserve or change stock. If inventory is insufficient when invoicing, the bill and stock movements roll back and the order remains confirmed.

These routes use `sales_orders.view`, `sales_orders.create`, `sales_orders.update`, `sales_orders.confirm`, `sales_orders.cancel`, and `sales_orders.invoice`. Issuing an invoice also requires `bills.create`. The Flutter Sales Orders screen supports draft entry, item and customer search, status filters, order details, confirmation, cancellation, draft deletion, and invoice issue.

## Sales bills and customer payments

`GET /bills` supports search by invoice number/customer, status, customer, date range, sorting, and pagination. `POST /bills` creates and issues an invoice. Each item requires an active inventory item, quantity, net weight, and sale rate per gram. Gross weight and making charge are optional; omitted making charge uses the inventory item's configured charge or zero. When gross weight is supplied it cannot be less than net weight; an unknown gross weight is stored as `null`, not zero. The server calculates each line as `net_weight_g × unit_rate + quantity × making_charge`, rounds to two decimal places, then applies the bill discount and tax percentage. These calculations use MySQL decimal arithmetic.

Creating or editing an unpaid bill updates inventory and records `sales_issue` or `sales_return` stock movements in the same database transaction. Stock shortage, an invalid discount, or a failed calculation rolls back the bill and stock changes together. Editing is limited to unpaid bills with no payment history. `DELETE /bills/{id}` voids an unpaid bill, returns its stock, and retains the invoice and movement history. Paid or partially paid bills cannot be edited or voided.

`POST /bills/{id}/payments` records a positive payment using `cash`, `bank`, `upi`, `card`, `cheque`, or `other`. The service locks the invoice, rejects a payment above the remaining balance, and updates the payment ledger and paid/partial status in one transaction. `GET /bills/{id}` includes invoice lines and payment history. `balance_due` is returned as a database-calculated decimal string. The Flutter invoice screen supports customer/item search, invoice creation/editing, payment recording, status filters, and void confirmation.

## Finance and expenses

`GET /finance/summary` requires `finance.view` and returns database-derived receivables, supplier payables, sales and purchases this month, customer and supplier payments this month, and expenses this month. All amounts are decimal strings; the endpoint does not estimate balances from directory records.

`GET /finance/transactions` requires `finance.view` and accepts `q`, `direction` (`income` or `outflow`), `from`, `to`, `page`, and `per_page`. It returns a unified, newest-first history of customer receipts, supplier payments, and expenses. The response only includes receipts for users with `bills.view`, supplier payments for users with `purchases.view`, and expenses for users with `expenses.view`; a user with none of those source permissions receives an empty list. The Flutter screen exposes text, direction, and date-range filters and pagination.

`GET /expenses` supports text search, category, date range, sorting, and pagination. Expense CRUD uses `expenses.view` and `expenses.manage`. An expense requires date, category, description, positive amount, and payment method; archive is soft delete. The finance screen reads the summary and expense list from these APIs and provides expense add/edit/archive forms.

## Dashboard and remaining notification coverage

Notification listing, read/dismiss operations, leave submission/review alerts, low-stock threshold alerts, and production assignment/status/stage alerts are implemented. The dashboard contains database-derived inventory, production, workforce, leave, finance, notification, and permission-scoped recent transaction summaries.
