# v33 Review Submit Fix
- Uses the completed booking passed by Booking Completed when available.
- When opened from Loyalty/Profile, resolves a real completed reservation from backend.
- If no completed reservation exists, resolves a real completed food order.
- POSTs to `/customer/reviews` and retries `/customer/reviews/submit` only for HTTP 404 compatibility.
- No fake booking/order IDs are generated.
