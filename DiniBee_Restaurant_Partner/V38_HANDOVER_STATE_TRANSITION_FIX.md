# v38 Restaurant Partner handover fix

- Backend SEATED state is displayed as `Handed Over`.
- Handed-over orders remain active so the owner sees a `Complete` action.
- Verify Token performs handover, refreshes backend state, shows success, and returns to details.
- Complete uses the dedicated `/complete` endpoint.
