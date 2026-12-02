# V32 Customer DiniTicket order count fix

- Orders & Tracking loads persisted DiniTickets from the backend, not only food preorder rows.
- Real token-only DiniTickets are shown in the DiniTicket filter.
- Linked food preorders enrich the same token row with items, amount, and kitchen state.
- Completed/cancelled/expired ticket state is synchronized into the tracker.
