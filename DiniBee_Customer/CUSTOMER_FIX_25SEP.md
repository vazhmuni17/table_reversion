# Customer App Fix - 25 Sep 2026

- VIP membership screen uses `GET /api/v1/membership-plans`.
- Payment Methods screen uses `GET /api/v1/customer/payment-methods/options`.
- Matching controllers are present in the supplied backend patch.
- Profile gallery/camera buttons now invoke a real image picker instead of placeholder snackbars.
- Selected profile photo is previewed in the UI. It is intentionally not claimed as server-persisted because the current backend has no customer avatar persistence contract.

## Runtime note
The screenshots show HTTP 404 for both membership and payment-method endpoints. That means the Spring Boot instance currently running on port 8080 does not contain the matching controllers (or is an older build). Stop it, build/run the patched backend, then restart the Flutter app.
