# v30 Restaurant Partner DiniTicket live-data fix

- Fixed DiniTicket provider loading before the persisted owner session is restored.
- DiniTicket now binds to the authenticated owner token + restaurant ID on the DiniTicket page itself.
- Same context is idempotent; changed login/restaurant forces a clean backend reload.
- Logout clears DiniTicket context, queue, menu, history and timers so the next login cannot inherit stale data.
- Failed early loads no longer permanently mark the provider as loaded; transient failures can retry.
- Live backend refresh remains every 10 seconds after context is valid.
- Public menu fallback now explicitly requests `serviceType=DINITICKET` and paginates beyond 100 menu items.
- Pre-orders, Live Queue and History continue to use the owner DiniTicket endpoint as the source of truth.
