# V63 DiniTicket 409 + Notification UX Fix

- DiniTicket advance action now waits for backend success.
- Removed false success toast on failed 409 transitions.
- On stale/conflict state, refreshes latest server state and retries once.
- If retry still fails, shows failure and keeps backend as source of truth.
- Success toast indicates customer notification was queued by backend audit flow.
