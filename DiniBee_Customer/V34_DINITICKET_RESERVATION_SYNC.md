# v34 customer synchronization fixes

- Booking Details polls the backend every 5 seconds so restaurant ARRIVED/CANCELLED/COMPLETED changes appear without reopening the screen.
- A 409 during cancellation now reloads the real booking status instead of leaving stale Confirmed UI.
- DiniTicket Live Token shows terminal COMPLETED/CANCELLED/EXPIRED/NO SHOW states from the backend.
