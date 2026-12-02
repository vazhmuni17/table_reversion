# v40 Restaurant Partner Table Booking Fixes

- Reservation payment status now comes from backend paymentStatus.
- Linked food orders populate Food Orders, Current Bill, and Pre-order items.
- Complete/Check In actions call real backend transitions and reload the reservation.
- Assign Table uses live restaurant table rows from the database instead of T4/T5 mock values.
- Edit Booking now opens a real editor for table, date/time, guests and special request.
