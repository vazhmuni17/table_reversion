30 Sep DiniTicket live fix
- DiniTicketProvider now reloads when authenticated owner token/restaurantId context arrives.
- This fixes direct navigation loading an empty snapshot before session context was attached.
- With valid context, backend DiniTicket request errors are no longer silently replaced by an empty mock snapshot.
