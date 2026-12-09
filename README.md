<div align="right">

**English** · [Bahasa Indonesia](README.id.md)

</div>

# MejaKita: offline-first cashier and kitchen for small eateries

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)](#tech-stack)
[![SQLite](https://img.shields.io/badge/SQLite-003B57?style=flat-square&logo=sqlite&logoColor=white)](#tech-stack)
[![Elixir](https://img.shields.io/badge/Elixir-4B275F?style=flat-square&logo=elixir&logoColor=white)](#tech-stack)
[![Phoenix](https://img.shields.io/badge/Phoenix-FD4F00?style=flat-square&logo=phoenixframework&logoColor=white)](#tech-stack)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=flat-square&logo=postgresql&logoColor=white)](#tech-stack)

MejaKita runs one small eatery or restaurant: ordering from the table, a kitchen screen, a cashier with many payment methods, ingredient stock and shift accounting. It keeps working when the internet is down. Customers scan a QR code and order; the order appears on the cashier tablet and the kitchen screen. The cashier closes the bill, prints a receipt and closes the shift. All transactions are stored on the device and synced to the server when the internet returns.

**Product form:** a Flutter tablet app for the cashier and kitchen (with a local SQLite database), a Phoenix server with LiveView for the customer's table ordering page, and real-time screens over Phoenix Channels.

## Table of contents

- [Background](#background)
- [Roles and permissions](#roles-and-permissions)
- [Features](#features)
- [Benefits](#benefits)
- [Design reference](#design-reference)
- [Architecture](#architecture)
- [Tech stack](#tech-stack)
- [Data model](#data-model)
- [Key flows](#key-flows)
- [Security and reliability](#security-and-reliability)
- [Testing](#testing)
- [Development phases](#development-phases)
- [Customization](#customization)
- [Status](#status)
- [Getting started](#getting-started)
- [Author](#author)

## Background

Small eateries work with paper order slips and a cash drawer: orders are shouted to the kitchen, a dish is forgotten, and bills are split by hand while the queue grows. Many cashier apps stop working when the internet drops in the middle of the lunch rush. Stock is counted at the end of the week, so the real cost of a plate and the daily profit are guesses.

A cashier that is reliable without internet and ordering from the table cut service time. Automatic stock and cash records make ingredient cost and profit visible every day.

## Roles and permissions

One client per installation, not multi-tenant. Roles are access control inside one eatery, enforced on the server and on the device. Hiding a menu in the app is never the control.

| Role | Who | Can | Cannot |
| --- | --- | --- | --- |
| **Owner** | The eatery owner | Everything: menu and prices, recipes and costs, promos, tax and service rules, users and PINs, devices, void and return approval, stock adjustments, reports, backups, settings | Delete the audit log |
| **Cashier** | Staff at the counter | Take orders, merge and split bills, take payments, print receipts, open and close their own shift, apply discounts within the limit, mark an item sold out | Void or return without the owner's PIN, see food cost or profit, edit recipes or prices, see other cashiers' shifts |
| **Kitchen** | Cooks and the pass | See the kitchen screen for their station, mark items cooking, ready or late, flag an ingredient as out | See prices, payments or reports, take payments |
| **Waiter** | Floor staff | Take and add to orders at a table, move tables, mark items served, request the bill | Take payments, void, apply discounts, see reports |
| **Customer** (no login, signed QR link) | A diner at a table | See the menu, order and add to the order for their own table, call a waiter, see their running bill | See other tables, prices of other orders, or any internal data |

Sensitive actions (void, return, discount above the limit, price override, stock adjustment, closing a shift with a variance, device revocation) require the owner's PIN and are always written to the audit log with who, what, why and when.

## Features

**Ordering**
- A QR per table with a signed token so it cannot be guessed or reused at another table; a rotating token can be switched on.
- Menus with add-on options and rules (must pick one, at most three), packages, notes per item and time-limited prices (for example a lunch set).
- A customer's order from the table appears as `pending` on the cashier tablet and can be auto-accepted or accepted by staff, by configuration, so a prank order does not reach the kitchen unchecked.
- Extra orders at the same table are merged into one bill; tables can be moved and combined, and a bill follows the table.
- Takeaway and delivery modes with a queue number; a paid takeaway order is handed over by number, an unpaid one is held.
- A menu item that is sold out disappears from the customer's page within seconds, and an order already placed for it is flagged for staff.
- Limits on one table's open orders and on item quantity, to stop accidental or abusive floods.

**Kitchen**
- A real-time kitchen screen, separation per station (grill, drinks, cold) and late flagging against a target time per dish.
- Staged serving per dish (starters first, mains later): the main is released to the kitchen only when the waiter fires it.
- A cancelled or changed item shows on the screen with a clear marker so the kitchen never cooks a withdrawn dish.
- The kitchen can mark an ingredient as out, which sets related menu items to sold out for the cashier at once.

**Cashier and payment**
- Split a bill per item, per person or evenly; rule-based discounts and promos; tax, service charge and rounding, applied in a fixed, documented order.
- Cash, dynamic QRIS and transfer through an adapter; partial payment, and a QRIS that never confirms is cancelled and switched to cash without losing the bill.
- Printing to several printers (cashier and kitchen) over Bluetooth or the local network; a printer that fails shows a retry and never blocks closing the bill.
- Void and return with the owner's PIN; a voided item that was already cooked is recorded as waste, not as a refund.
- Shift: opening cash, cash in and out with a reason, a blind closing count and the difference recorded against the cashier.
- Offline first: every order and payment is saved on the device with a unique number per device (for example `MKT-A2-20261209-0031`), so two tablets never collide and a repeated upload never records a bill twice.

**Stock and cost**
- A recipe per portion (bill of materials) with a waste factor, automatic stock deduction when an item is served, and low-stock alerts.
- A menu item whose ingredient runs out is automatically marked sold out.
- Goods receipt with a purchase cost, moving-average cost per ingredient, and stock counts with a reason for each adjustment.
- Food cost per menu item and gross profit per day, shown to the owner only.
- Stock can go negative when devices sync late; the item is flagged until the owner reviews it.

**Customers and reports**
- Members and loyalty points with rules (earn rate, expiry, redemption limit); points are earned only on paid bills.
- Reports: sales per hour, category and payment method; best sellers; food cost; cash difference; late dishes; spreadsheet export.
- An end-of-day summary for the owner.

**Administration**
- Device registration with revocation; a revoked tablet loses access at its next sync, and its local data is encrypted.
- Daily backup with retention and a documented restore.
- An immutable audit log filtered by user, action and date.

## Benefits

**For the owner:** the cashier never stops because of the internet, cash and stock are monitored, and profit is visible daily.

**For customers:** order from the table without queueing and pay the way they want.

## Design reference

A style reference, not a copy. Images are in `../../refrensi-design/`.

- `web/dashboard/dashboard-confidency-order-queue.png`: a grouped white sidebar (Command, Commerce, Finance), a row of six statistic cards with green and red up/down arrows, then an orders table with status filter tabs (All, Unfulfilled, Processing, Fulfilled) and softly coloured status badges. A purple accent, pagination under the table and an "auto-refreshing" note in the corner.
- Used on the kitchen and cashier order queue: summary cards (orders, in progress, done, today's revenue), status filter tabs, a table with payment-status and kitchen-status badges, and an auto-refresh indicator.

## Architecture

```mermaid
flowchart LR
    A["Cashier tablet"] -- "sync + Channels" --> D["Phoenix"]
    B["Kitchen tablet"] -- "sync + Channels" --> D
    C["Customer QR<br/>LiveView"] --> D
    D --> E[("PostgreSQL")]
    D --> F["Oban"] --> G["Payment adapter"]
```

Each tablet keeps a local SQLite; the operation queue is sent when online.

## Tech stack

The cashier and kitchen use tablets in an environment with an unstable connection, so a native app with a local database. The kitchen and cashier screens need real-time updates with many small, long-lived connections.

| Layer | Technology | Why |
| --- | --- | --- |
| Cashier and kitchen app | Flutter (Android tablet) with SQLite (Drift) | Works fully offline and supports Bluetooth printers. |
| Customer order page | Phoenix LiveView | Orders arrive in real time without building a separate app. |
| Backend | Elixir (Phoenix) | Many light, fault-tolerant real-time connections. |
| Real-time updates | Phoenix Channels | The kitchen and cashier screens update instantly. |
| Database | PostgreSQL, one database per client | Transactions for stock and bills. Not multi-tenant. |
| Scheduled jobs | Oban | Automatic shift closing, reports and backups. |
| Synchronisation | An operation log with a sequence number per device | Idempotent sync and clearly visible stock conflicts. |
| Integration | Payment and printers through adapters | Can be switched off by configuration. |

## Data model

Table, TableToken, Menu, Option, OptionRule, Package, Order, OrderItem, Station, Bill, BillSplit, Payment, Shift, CashMovement, Ingredient, Recipe, StockMovement, Member, PointEntry, Promo, Device, SyncOperation, AuditLog.

## Key flows

- **Order:** new, accepted, cooking, ready, served, billed, paid. Branches: `cancelled`, `void` (PIN permission) and `return`. Every status change is written to the audit log.
- **Staged serving:** items grouped in courses; a later course is held until the waiter fires it.
- **Payment:** bill closed, payment method chosen (cash, QRIS, transfer, split), confirmed, receipt printed; a QRIS that times out reverts to open.
- **Sync:** local operation, queued, sent, acknowledged by the server; a duplicate is ignored by its device sequence number, and a conflict (stock, price changed meanwhile) is flagged for review, never silently overwritten.
- **Shift:** open, closing (blind count), closed with the variance, then locked.
- **Device revoke:** the owner revokes, the server refuses the next sync, and the tablet wipes its local data.

## Security and reliability

- Authorisation is checked on the server for every request and on the device for local actions; roles and limits come from the server.
- Signed QR tokens per table; the owner's PIN for void and return; PINs are hashed and rate limited.
- Money is stored as integer rupiah; tax, service charge and rounding follow one documented order.
- Data on the tablet is encrypted; a device's access can be revoked from the server.
- Sync is idempotent per operation, and an order or payment cannot be lost if the app is closed mid-process.
- Payments from the provider are verified and idempotent.
- The customer ordering page is rate limited and exposes only that table's own data.
- Encrypted daily backup and restore tests.

## Testing

- Unit tests for bill splitting, tax, service charge and rounding, and for the order in which they are applied.
- Property-based tests for synchronisation: different operation orders give the same result, and replaying an operation twice changes nothing.
- A concurrency test for the last item sold from two devices, and two tablets closing the same bill.
- Resilience when the internet drops mid-transaction and when a printer fails mid-receipt.
- Permission tests for every role against every sensitive action.
- A real-time test: a new order appears on the kitchen screen and a sold-out item disappears from the customer page within seconds.

## Development phases

1. Ordering, kitchen and cash cashier.
2. Offline and synchronisation.
3. Digital payment, printers and shifts.
4. Stock, recipes and reports.

## Customization

Business name, logo, colours, menu, prices, add-on options, table numbers, tax and service charge, promo rules, loyalty rules and receipt format, through configuration. One client per installation, not multi-tenant.

## Status

The project skeleton is installed and tested: a Phoenix server (`backend/`, generated with LiveView and Ecto for PostgreSQL) with its generated tests passing, and a Flutter tablet app (`tablet/`) with a passing widget test and CI. Oban, Phoenix Channels, Drift and SQLite, the sync log, the database schema and the customer ordering page are not implemented yet, and none of the features above exists. The Android APK has not been built, because the Android SDK was not available when the skeleton was made. The front-end asset build (Tailwind and esbuild, which Phoenix downloads on first use) was not run.

## Getting started

### Requirements

- Elixir 1.20+ with Erlang/OTP 29 (tested with Elixir 1.20.5)
- PostgreSQL 17+ running locally
- Flutter 3.44+ (stable)

### 1. Backend (Phoenix)

```bash
cd backend
mix deps.get
mix test                       # creates and migrates the test database
mix phx.server                 # http://localhost:4000
```

The database user and password come from `PGUSER` and `PGPASSWORD` (default `postgres`/`postgres`) and the host from `PGHOST`; see `.env.example`. For the development database run `mix ecto.setup` first.

### 2. Cashier and kitchen app

```bash
cd tablet
flutter pub get
flutter run                    # needs a connected Android tablet or emulator
```

### Tests

```bash
cd backend && mix format --check-formatted && mix compile --warnings-as-errors && mix test
cd tablet && flutter analyze && flutter test
```

### Deployment

Containerisation is done by hand on the VPS and is not part of this repository.

## Author

**Rizky Eka Haryadi**  
[GitHub](https://github.com/Rizky28eka) · [LinkedIn](https://www.linkedin.com/in/rizky28eka/) · [Portfolio](https://heyeka.io)
