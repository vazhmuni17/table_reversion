# Restaurant Owner ↔ Spring Boot contract fixes

Verified against the uploaded `BookEat_Backend_Phase1_Phase15_Zoho` source.

## Fixed
- Removed Floor Plan control from onboarding Table Setup (kept existing UI/workflow otherwise).
- Table Setup now persists the onboarding table/seat plan and also creates missing Phase-4 live table records through `/owner/restaurants/{id}/tables`, so table management and customer availability can use the same DB-backed tables.
- Live-table sync is idempotent by table number and updates the restaurant optimistic-lock version after each create.
- Menu category list parser supports the backend `PageResponse.content` envelope.
- Menu category create/update/delete now fetch the current restaurant version before mutation, preventing stale-version 409s.
- Menu item create/update/availability/delete now use the current **restaurant** version (not the menu item's own version), matching `MenuRequests`.
- DiniTicket settings PUT now sends the complete required `DiniSettings` DTO and current restaurant version instead of partial payloads with `version: 0`.
- Restaurant logo upload uses the backend document API with `DocumentType.LOGO` and multipart request handling.
- Restaurant logo display resolves the configured API origin and includes the owner Bearer token because backend document downloads are private/authenticated.
- Logo removal now uses the real backend document delete endpoint after finding the active LOGO document; the nonexistent `/logo` delete route is no longer used.

## Backend contracts verified
- `/api/v1/owner/restaurants/{restaurantId}/tables`
- `/api/v1/owner/restaurants/{restaurantId}/menu/categories`
- `/api/v1/owner/restaurants/{restaurantId}/menu/items`
- `/api/v1/owner/restaurants/{restaurantId}/diniticket-settings`
- `/api/v1/owner/restaurants/{restaurantId}/documents`

## Runtime validation
Flutter/Dart SDK is not installed in this execution environment, so `flutter analyze` and a live localhost E2E run could not be executed here. The modified Dart files were structurally checked for balanced braces/parentheses and were matched directly to the uploaded backend DTO/controller contracts.
