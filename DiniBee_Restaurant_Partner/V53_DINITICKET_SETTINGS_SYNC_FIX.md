# V53 Restaurant Partner DiniTicket settings sync

- Enabling DiniTicket now persists `allowRemoteJoin=true`, matching the UI text “Allow customer pre-bookings and live tokens”.
- Enabling also keeps pre-order enabled for the active DiniTicket workflow.
- Disabling DiniTicket writes `allowRemoteJoin=false`.
- Removed the unsafe local default that showed DiniTicket enabled when backend data could not be loaded.
