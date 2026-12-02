# v26 Restaurant Partner live DiniTicket fix
- Keeps backend ticket version in owner state and sends the live version on queue actions instead of hard-coded version 0.
- Loads DiniTicket preorder food/items/customer/amount from the restaurant food-order API and joins them by diniTicketId.
- Maps live menu sellingPrice, foodType and diniTicketPreOrderAvailable correctly.
- Queue/menu/preorder pages remain backed by persisted backend data.
