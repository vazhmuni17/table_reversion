# V62 DiniTicket 409 Read Resilience

- DiniTicket snapshot no longer blanks Menu / Pre-orders / Live Queue / History when an older backend returns HTTP 409 for ticket listing.
- A 409 from the owner ticket list is treated as a compatibility condition; live queue, session menu, restaurant settings and other DiniTicket data continue loading.
- Designed to pair with backend v56 read-only GET fix.
