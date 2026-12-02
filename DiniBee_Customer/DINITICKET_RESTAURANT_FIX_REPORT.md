# DiniTicket + Restaurant Backend Fix

Modified files:
1. lib/screens/dineticket_screen.dart
2. lib/data/repositories/menu_repository.dart
3. lib/data/models.dart
4. lib/screens/discovery_screens.dart

Changes:
- Removed the three hardcoded DiniTicket menu items/prices/quantities.
- DiniTicket now loads the selected restaurant menu from `/restaurants/{restaurantId}/menu?serviceType=DINITICKET`.
- Menu categories/items/prices/descriptions/images are mapped from backend response.
- Checkout summary and total are calculated from backend menu items selected by the customer.
- Empty/error/loading states added; no fake menu is injected when backend returns empty.
- Restaurant list now explicitly calls `/restaurants/search?serviceType=RESTAURANT` rather than depending on the server default.

Important backend condition:
If the Restaurants page still shows 0 after this change, the API itself is returning no customer-visible RESTAURANT-service restaurants. The restaurant must be approved/active and have the RESTAURANT (dine-in) service active in the backend/database. Do not add frontend mock restaurants to hide that condition.
