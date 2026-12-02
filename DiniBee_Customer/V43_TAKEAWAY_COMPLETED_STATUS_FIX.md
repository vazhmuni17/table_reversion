# v43 Takeaway completed status fix

- Customer Orders & Tracking now treats backend `COLLECTED` as the terminal completed state for Takeaway orders.
- A restaurant-completed order therefore fills the final **Completed** step instead of staying at **Picked Up**.
- `SERVED` / `HANDED_OVER` remain the intermediate handover state for DiniTicket.
- Added explicit All / DiniTicket / Takeaway icons to the order filters so the two order types are visually distinct.
- Existing DiniTicket ticket icon and Takeaway restaurant icon remain on each order card.
