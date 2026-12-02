# DiniBee Customer v55

Based on v54 Food Image + App Icon Fix.

Changes:
- Orders & Tracking card alignment made responsive for narrow phones; payment status no longer squeezes restaurant name/order details.
- Remaining explicit orange accents changed to DiniBee gold tones.
- Android/iOS installed app display name set to DiniBee.
- Android/iOS/web launcher icons rebuilt from the supplied glossy DiniBee bee emblem.
- BrandMark cloche icon replaced by supplied glossy DiniBee bee emblem on Welcome, Login, Register and Home header/drawer locations.
- Personal Information rows (Full Name, Phone Number, Email Address) now open a real edit dialog.
- Profile edits call PUT /api/v1/customer/profile and refresh live profile after save.

Backend companion patch required for profile persistence:
- PUT /api/v1/customer/profile
- Supports firstName, lastName, phoneNumber and email.
- Duplicate email is rejected.
- Changing email resets emailVerified=false.
