# v31 DiniTicket Order Tracking Fix

- Removed orphan/legacy DiniTicket food-order rows from the customer tracker. A DiniTicket order is shown only when its linked backend DiniTicket can be loaded for the logged-in customer.
- DiniTicket order cards continue to come from `/api/v1/customer/orders`; no local/sample order list is used.
- The linked `/api/v1/customer/dinitickets/{id}` state is now authoritative for terminal status.
- A completed ticket forces the linked customer tracker card to `COMPLETED`, preventing the UI from remaining on Confirmed/Handed Over after restaurant handover.
- Cancelled/expired/no-show tickets no longer look like active confirmed orders.
- Existing 5-second API refresh remains enabled, so owner status changes appear without reopening the screen.
