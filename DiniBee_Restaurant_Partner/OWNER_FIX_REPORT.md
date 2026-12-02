# Restaurant Owner fixes

- Removed the Floor Plan button from onboarding Table Setup.
- Menu Management now refreshes restaurant settings/categories and menu items from the backend whenever the screen opens.
- Menu category response parsing now supports paged/list/nested API envelopes instead of silently showing zero categories.
- Logo upload now sends the current restaurant version in multipart metadata, matching onboarding document uploads.
- Dashboard loads restaurant settings so the logo uploaded during onboarding is available to RestaurantLogo widgets.
- RestaurantLogo supports absolute and backend-relative logo URLs and falls back only when no usable logo is returned.

No UI redesign was performed. Backend DTO/API code was not included in this upload, so request-contract changes beyond the existing documented Flutter contract were not invented.
