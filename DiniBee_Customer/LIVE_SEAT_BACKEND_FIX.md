# Live Seat Backend Fix

Updated restaurant detail availability to remove sample seat inventory.

- Removed hardcoded 50/32/18 totals.
- Removed hardcoded 2/4/6/8/10-seater inventory and fake free/full counts.
- Restaurant detail now calls `GET /restaurants/{restaurantId}/availability` for today's date.
- Summary/category cards render only when those values are actually returned by the backend.
- If the backend returns only slots, the page shows the live slot count instead of inventing seat counts.
- If the backend returns no availability, the UI explicitly says so.
- Bottom sticky bar no longer says `18 seats available`; it uses live API data.
- Added retry/refresh.
- Hero image now uses the restaurant backend image rather than a bundled generic restaurant photo.
- Removed fixed 11 AM–11 PM opening-hours claim and fixed amenity tags from this page because they were not sourced from the current restaurant DTO.
- Removed the `$$` fallback price level from discovery mapping.

## Backend contract note
The current Flutter project only proves the availability route already used by the booking flow. This client accepts optional backend fields such as `totalSeats/bookedSeats/availableSeats` and `categories/seatCategories/tableCategories`. If the backend availability response does not provide seat summary/category data, Flutter intentionally does not fabricate it.
