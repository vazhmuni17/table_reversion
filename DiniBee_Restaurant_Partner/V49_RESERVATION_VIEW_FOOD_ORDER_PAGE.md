# v49 Reservation View Food Order Page

- Replaced the placeholder "Open Food Orders..." snackbar from Reservation Details.
- Added a dedicated Booking Food Order page linked to the selected reservation ID.
- Loads only live backend food orders whose reservationId matches the booking.
- Shows booking/customer/table/time/guest summary and the current bill.
- Shows all linked food orders, items, quantities, prices, payment status and order status.
- "View Order Details" opens the existing live Food Order Details screen.
- Refresh button reloads RestaurantOperationsProvider from backend.
- Returning from an order detail refreshes the reservation food-order page and Reservation Details.
- No mock food order rows are generated.
