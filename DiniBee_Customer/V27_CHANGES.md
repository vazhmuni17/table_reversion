# v27 Customer integration
- Uses backend `/customer/dinitickets/current` state and persisted DiniTicket food orders.
- DiniTicket pre-orders are created through `/customer/orders` with `DINITICKET_PREORDER` and `diniTicketId`, so they are available to order tracking.
- Review calls use `/customer/reviews`; the v27 backend exposes GET and POST on the same route.
