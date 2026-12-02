# BookEat 14 issue integration status

This patch continues the live-data integration without redesigning UI.

- Social provider authentication: BLOCKED until Google/Apple/Facebook provider IDs, redirect URIs and secrets are configured. Existing fake success must not be treated as authentication.
- Cuisine button: patched previously.
- Home/detail media: backend cover/logo mapping present.
- Availability/time slots: backend `/restaurants/{id}/availability` repositories present and authoritative.
- Dynamic mock removal: remaining static seat-selection floor-plan must not be treated as authoritative; booking availability remains backend-authoritative.
- Razorpay: backend create/verify is server-priced; secrets removed from source defaults. Flutter payment repository added.
- Coupons: live backend validation repository added; final payment creation revalidates coupon server-side.
- Cart totals: authoritative payable amount comes from payment create response, not Flutter display math.
- On-the-Way: discovery is backend-driven; route matching requires a backend route/geospatial endpoint to be genuinely route-aware.
- Multiple orders: order status now always fetches complete backend list rather than lastOrderId only.
- Order status: list/detail endpoints remain backend source of truth.

No runtime PASS is claimed because Flutter SDK/Maven are unavailable in this execution environment and provider credentials are not supplied.
