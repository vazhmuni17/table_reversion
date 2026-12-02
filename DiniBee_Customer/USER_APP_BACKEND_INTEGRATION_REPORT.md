# BookEat User App Backend Integration Audit

Source of truth checked against the uploaded Spring Boot backend.

## Corrected in this package
- `lib/core/api_client.dart`: public auth calls no longer receive Bearer tokens; refresh now uses the backend's real `/auth/refresh-token` contract, stores rotated tokens, retries a protected request once, and clears the session only when refresh fails.
- `lib/data/repositories/auth_repository.dart`: logout calls the real `/auth/logout` endpoint before local cleanup.
- `lib/data/repositories/reservation_repository.dart`: regular reservation payload now matches backend `BookingRequests.Create` (`restaurantId`, `tableId`, `startsAt`, `guestCount`, `specialRequest`) and includes the required idempotency key. Reservation listing uses the real page response and resolves restaurant display data from `/restaurants/{id}` instead of inventing restaurant metadata.
- `lib/data/repositories/takeaway_repository.dart`: uses the real customer takeaway listing endpoint.
- `lib/data/repositories/discovery_repository.dart`: uses real discovery endpoint.
- `lib/data/repositories/menu_repository.dart`: uses real public menu endpoint.
- `lib/screens/bookings_screens.dart`: My Bookings loads real reservation + takeaway data and shows empty state when backend has no records; the old screenshot's sample booking/waitlist card is not injected.

## Verified backend customer API surface
The uploaded backend contains real customer APIs for auth, discovery/favorites, availability, reservations, group bookings, corporate bookings, food orders, takeaway/on-the-way, DiniTicket, GPS/QR check-in, dining sessions, payments/refunds, wallet/rewards, reviews, notifications, support and coupon validation.

## Important remaining frontend-local/demo workflows
These still require screen-by-screen refactoring before the whole Flutter application can truthfully be called fully backend-driven:
- `lib/data/group_booking_state.dart`: generates local group IDs/invite links and keeps members/orders in memory.
- `lib/screens/group_booking_screens.dart`: contains sample guest/menu values.
- `lib/core/dine_in_sync_bridge.dart`: contains an in-memory simulated dining/table workflow used by multiple screens.
- `lib/screens/auth_screens.dart`: still contains a visible demo OTP label.
- some completion/review presentation screens contain fixed example table/date text.

These were not blindly deleted because multiple existing screens depend on those state objects; deleting them would break the app. They must be replaced with backend DTO-backed repositories and screen state together.

## Runtime status
Static source audit completed. Flutter SDK is not installed in this execution environment, so `flutter analyze` and live Spring Boot/PostgreSQL E2E execution are BLOCKED here. Do not label the entire app CONNECTED_AND_TESTED until those tests run locally.
