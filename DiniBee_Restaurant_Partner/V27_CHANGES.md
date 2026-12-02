# v27 Restaurant Partner fixes
- DiniTicket provider refreshes the backend snapshot every 10 seconds after authenticated restaurant context is restored.
- Dashboard, Live Queue, Pre-orders, History and token counts use the same refreshed snapshot.
- DiniTicket menu falls back to the public live restaurant menu when the logged-in manager does not have MENU_MANAGE, instead of silently showing an empty page.
- Logout/login context forces a new backend snapshot.
