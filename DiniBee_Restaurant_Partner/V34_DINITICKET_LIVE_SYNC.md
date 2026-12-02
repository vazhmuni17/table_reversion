# v34 Restaurant Partner DiniTicket live synchronization

- DiniTicket provider binds to every authenticated restaurant even when the restored session service list is stale.
- Backend /live current token no longer gets erased by a transient current:null response when persisted ticket data contains an active token.
- DiniTicket status changes are backend-first; the owner UI no longer shows a fake local Completed state when a REST transition fails.
