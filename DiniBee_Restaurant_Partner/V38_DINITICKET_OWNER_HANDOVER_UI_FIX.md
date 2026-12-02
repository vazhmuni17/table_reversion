# V38 Restaurant Partner DiniTicket fixes

- Verify Token now calls the backend handover immediately and exits the verification page on success.
- DiniTicket food HTTP image URLs use Image.network instead of being treated as Flutter assets.
- Estimated waiting time is read from backend ticket estimatedWaitMinutes (derived from DiniTicket settings).
- Call icon opens the customer's phone number using a tel: URL.
