30 Sep live-data fixes
- Restaurant detail uses /restaurants/{id}/availability scoped by restaurantId. It intentionally shows only ACTIVE/AVAILABLE tables that fit guest count and reservation rules; it does not mix another restaurant's tables.
- Booking date now has a calendar picker on the right; selected date reloads backend availability.
- Completed receipt screen no longer contains hard-coded food/bill/customer values. It loads reservation + food orders from backend and can generate/share/download a PDF receipt.
- Takeaway order status remains backend-driven and polls every 5 seconds, so owner status changes propagate to the customer status screen.
