# Backend Integration Contract

This repository contains the Flutter Restaurant Owner application only. The
session and onboarding layers expose stable contracts for a Spring Boot API,
but no backend or PostgreSQL source code is fabricated in this package.

## Onboarding request

`RestaurantOnboardingModel.toOnboardingRequest()` emits:

```json
{
  "restaurantName": "DiniBee Restaurant",
  "services": ["RESTAURANT", "TAKEAWAY", "DINITICKET"],
  "approvalStatus": "PENDING"
}
```

At least one service is required before the request can be submitted.

## Login and refresh response

`OwnerSession.fromLoginResponse()` consumes:

```json
{
  "token": "jwt-token",
  "owner": {
    "id": 25,
    "restaurantId": 8,
    "restaurantName": "DiniBee Restaurant",
    "approvalStatus": "APPROVED",
    "services": ["RESTAURANT", "DINITICKET"]
  }
}
```

The same authoritative owner/service fields should be returned when refreshing
the session. Flutter securely caches the last session, then refreshes it through
`OwnerAuthApi` on automatic login.

## PostgreSQL ownership model

Keep one owner and one restaurant, with multiple service rows. A suitable
existing-architecture equivalent is:

```text
restaurant_services
  restaurant_id  -> restaurant.id
  service_type   -> RESTAURANT | TAKEAWAY | DINITICKET
```

Add a unique constraint on `(restaurant_id, service_type)`. Existing legacy
token-service values should be migrated to `DINITICKET`; new writes must use
only the three identifiers above.

## Authorization rule

Every protected Spring Boot endpoint must derive the owner and restaurant from
the authenticated JWT/session and verify the required service. Never authorize
an operation from a client-supplied `restaurantId` alone. Flutter route hiding
and guards improve UX, but backend authorization remains mandatory.

## Restaurant operations contract

All dine-in booking types use one reservation resource and the exact backend
booking identifiers `REGULAR`, `GROUP`, and `CORPORATE`. The dashboard total is
derived from the provider response as `regular + group + corporate`; it is not a
separate hardcoded UI value.

```json
{
  "id": "CB3091",
  "restaurantId": 8,
  "bookingType": "CORPORATE",
  "date": "2025-05-22",
  "time": "19:30:00",
  "guestCount": 25,
  "tableId": "PRIVATE_DINING",
  "status": "CONFIRMED",
  "paymentStatus": "INVOICE_DUE"
}
```

Group and corporate bookings keep one individual order per guest/participant.
The combined order returned to the owner is a read-only aggregation; it must not
become a shared editable customer cart. Corporate extensions should reference
the reservation through related company, event, participant, budget, billing,
invoice, payment, and recurring-schedule resources.

`RestaurantOperationsService` is the Flutter boundary for loading the owner
snapshot and updating reservation/food-order states. Its notification hook is
only an integration point. Connect it to the existing REST, WebSocket, or push
stack when the backend supports live events; this project does not fabricate a
socket connection.

## Service ownership

- `RESTAURANT`: Reservations, Food Orders, Tables, Restaurant Menu
- `TAKEAWAY`: Regular and On-the-Way takeaway
- `DINITICKET`: Pre-orders, live token queue, call token, verification

The `/tables`, `/reservations`, `/food-orders`, and `/menu` routes require
`RESTAURANT`; `/takeaway` requires `TAKEAWAY`; and `/diniticket` requires
`DINITICKET`. Customers, payments, invoices, analytics, notifications, and
settings are approved-owner common operations.
