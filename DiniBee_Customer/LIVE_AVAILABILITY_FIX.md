# Live availability fix

- Fixed customer availability query parameter from `guestCount` to backend-required `guests`.
- Fixed parser to read backend `availableTimeSlots` and `availableTables` fields.
- Restaurant detail now shows real owner-created available tables returned by Spring Boot.
- Restaurant detail shows backend availability reason/message instead of mock seat data.
- Booking date/time page shows live time slots from `startsAt`.
- Restaurant cover uses onboarding `coverImageUrl`.
- Restaurant icon/logo uses onboarding `logoUrl`.
- No mock table counts or fallback time slots were added.
