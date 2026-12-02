# V64 Customer Cancelled Tracking + Live Table Group Fix

- Cancelled / no-show / expired DiniTicket status is authoritative in Orders & Tracking and cannot be overwritten by an older linked food-order status.
- Replaced the hard-coded 1-10 table layout with backend live available tables for the selected date/time/guest count.
- Live tables are grouped by actual capacity, so 2-seater and 4-seater tables render as separate groups and selectable cards.
- Selected table id/capacity now follows the actual backend table record.
