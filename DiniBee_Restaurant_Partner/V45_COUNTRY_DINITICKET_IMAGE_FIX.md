# V45 Country + DiniTicket Food Image Fix

## Restaurant onboarding country
- The Location step displays `INDIA` when the stored onboarding country is empty or `IN`.
- The existing request normalization is retained: `INDIA` is converted to ISO `IN` before the backend request is sent.
- Existing backend/database country contracts are therefore unchanged.

## DiniTicket menu food images
- The Restaurant Partner DiniTicket Menu now renders the persisted backend `imageUrl` first.
- It only falls back to the item's local asset when no backend image URL exists.
- Backend `/api/...` media paths are resolved as network URLs by the existing `_DiniTicketFoodImage` widget, preventing HTTP URLs from being interpreted as Flutter assets.
