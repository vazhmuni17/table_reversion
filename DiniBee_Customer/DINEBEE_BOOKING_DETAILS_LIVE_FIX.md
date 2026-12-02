# DiniBee Booking Details live-data fix

- Removed the seeded/demo dine-in booking records from `DineInSyncBridge`.
- Booking Details now requires the selected `BookingSummary.id` and calls `GET /customer/reservations/{id}`.
- Restaurant details are loaded using the reservation's `restaurantId` via `GET /restaurants/{restaurantId}`.
- Booking number/reference, date, time, table, capacity, guest count, reservation status, arrival status, restaurant name and cuisine are rendered from backend responses.
- Missing backend values render as `—`; no `Today`, `7:18 PM`, `T12`, `4 Seats`, `2 People`, or `Multi Cuisine Restaurant` fallback is generated.
- Arrival message is derived from backend `arrivalStatus` / reservation status.
- Visible app title and remaining customer-facing BookEat wording touched by this flow were renamed to DiniBee. Internal Dart class/widget/font identifiers were intentionally not renamed to avoid breaking code.
- Existing Booking Details visual structure was preserved.
