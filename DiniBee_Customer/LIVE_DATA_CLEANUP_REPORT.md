# BookEat live-data cleanup

Updated from the uploaded BookEat Flutter project without redesigning the UI.

## Fixed
- Table booking restaurant header now uses `BookingDraftState.restaurant` instead of `Default Restaurant`.
- Booking dates are generated from `DateTime.now()` for the next seven days.
- Booking time slots call `GET /restaurants/{restaurantId}/availability` and no longer use the fixed 2024 slot list.
- Changing date/guest count reloads availability.
- Selected live date/time is stored in `BookingDraftState` before continuing.
- Added `BackendImage` so backend image/download paths are loaded through authenticated Dio instead of `Image.asset`.
- Restaurant detail logo and booking restaurant image use backend-aware image loading.
- Removed the hardcoded Bengaluru home address; it now displays `Select location` until real location data is supplied.
- Removed sample Group host/contact/request values; initial date/time use the device's current date/time.
- Removed sample Corporate account/contact/event/budget/participant values; initial date/time use current date/time.
- Corporate combined order now aggregates actual participant order items from state rather than the fixed biryani/pizza sample list.
- Removed historical hardcoded corporate invoice number/event/date/due date fallbacks.

## Important remaining integration work
Some legacy screens elsewhere in the project still contain demo values, especially old booking-history/detail screens and deeper group/corporate flows. The uploaded Flutter ZIP does not contain the Spring Boot source, so exact Group/Corporate request/response DTOs cannot be safely implemented from this ZIP alone. These should be wired against `/customer/group-bookings` and `/customer/corporate-bookings` after verifying the backend DTO contracts rather than inventing payloads.

## Run locally
```
dart format lib
flutter analyze
flutter run -d edge
```
