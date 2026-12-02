# Restaurant Owner App

A production-structured Flutter UI recreated from the supplied **Restaurant Owner App** PowerPoint reference.

## Included screens

- Login
- Multi-service onboarding with Restaurant, Takeaway, and DiniTicket selection
- Pending, approved, and rejected owner access states
- Dashboard
- DiniTicket dashboard, pre-orders, live queue, menu, settings, verification, and history
- Takeaway Orders with Regular and On-the-Way customer journeys
- Reservations with All, Regular, Group, and Corporate workflows
- Group guests, individual orders, combined order view, and split payments
- Corporate participants, budgets, billing, invoices, and recurring events
- Menu management and add menu item
- Food orders and order details
- Analytics
- Settings and profile
- Menu categories
- Edit restaurant
- Earnings and payout summary
- Customers, cross-service payments, invoices, and operational notifications

The project uses Flutter widgets, bundled local assets, and the packages declared in `pubspec.yaml`.

## Main routes

- `/welcome`
- `/login`
- `/onboarding`
- `/dashboard`
- `/food-orders`
- `/diniticket`
- `/takeaway`
- `/takeaway/on-the-way`
- `/reservations`
- `/tables`
- `/customers`
- `/payments`
- `/invoices`
- `/notifications`

On Flutter Web, selecting a bottom-navigation tab also updates the browser route.

## Run

Prerequisites: Flutter 3.44 or newer, Dart 3.12 or newer, Android SDK, and JDK 17.

```bash
flutter pub get
flutter run
```

## Build

```bash
flutter build apk --release
flutter build appbundle --release
```

The bottom navigation is generated from the approved owner services. Home is
always present; Restaurant adds Food Orders and Reservations, Takeaway adds
Takeaway Orders, and DiniTicket adds the token module. Every root screen keeps
the same 48 px top spacing as the supplied references.

Shared mock data is kept in `lib/data/mock_data.dart`. Restaurant operations,
DiniTicket, Takeaway, authentication, session restoration, and onboarding submission use feature-level
interfaces, so their mock adapters can be replaced with REST implementations
without changing the presentation layer. The enabled services are restored from
secure storage and refreshed through the authentication API contract. The real
backend must remain the source of truth and enforce the same service permissions.
See `BACKEND_INTEGRATION.md` for the exact request, response, persistence, and
authorization contract.
