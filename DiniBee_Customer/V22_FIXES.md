# v22 fixes
- Takeaway checkout reads authenticated customer name/email/phone from `/customer/profile` and displays them read-only.
- Removed hardcoded `johndoe@email.com`.
- Menu repository no longer substitutes the same chef photo for missing food images; live backend imageUrl is used.
- Restaurant detail profile information is condensed into the requested compact restaurant header style with cuisine/type, location, address and Open/in-out time.
