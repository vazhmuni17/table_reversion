# v37 DiniTicket checkout refresh fix

- Customer checkout refreshes the live DiniTicket menu immediately before creating the preorder.
- Existing selected quantities are rebound to the current backend menu item IDs by food name.
- If an owner removed a selected food while checkout was open, the customer receives a clear refresh/review message instead of submitting a stale ID and getting HTTP 409.
