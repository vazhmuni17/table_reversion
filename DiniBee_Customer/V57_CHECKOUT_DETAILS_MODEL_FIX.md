# V57 Checkout Customer Details Model Fix

- Restored the Takeaway Pickup Details customer section to the requested input-field visual model.
- Full Name, Phone Number, and Email Address remain read-only on checkout.
- Values continue to load from the live authenticated customer profile with cache fallback.
- Added ValueKey values so freshly loaded profile data is reflected after the async profile request completes.
- Profile editing remains available only on the Profile screen.
- All v56 order-tracking, restaurant-logo, DiniTicket live-status, branding, gold-theme, and production API fixes are retained.
