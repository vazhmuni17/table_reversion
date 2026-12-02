# v39 DiniTicket image + public order ID UI

- Treat backend `/api/...` DiniTicket image paths as network images.
- Keep placeholder only for truly missing/unreachable files.
- DiniTicket order UI already prefers backend `orderNumber`; backend v39 backfills old long FO/UUID order numbers to 4-character public IDs.
