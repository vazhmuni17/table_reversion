# V64 DiniTicket History / Cancel / No Show Fix

Restaurant Partner fixes:
- History period filters now use backend `issuedAt` timestamps.
- Today shows today only.
- Yesterday shows yesterday only.
- This Week shows current Monday-Sunday week only.
- Custom opens a date-range picker and filters inclusively.
- Completed / Cancelled / No Show filters apply inside the selected period.
- Summary counts also respect the selected period.
- Added empty-state message when a selected filter has no rows.
- Cancel Order and Mark No Show now await the server result, refresh stale versions, and retry once on optimistic-lock conflicts.
- Cancel Order now calls the dedicated owner cancel endpoint.
