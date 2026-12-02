# v40 Customer Table Booking Fixes

- Booking details and reservation status refresh from backend every 5 seconds.
- ARRIVED is treated as an actual arrival state instead of 'Arrival status unavailable'.
- Booking food pre-orders are persisted to /customer/orders and online payments are verified through backend/Razorpay.
- Booking details load real linked food orders and backend payment status rather than draft/mock values.
- Arrived/dining customers can open the restaurant's live menu and add food to their table booking.
