# Customer endpoint map from uploaded Spring Boot backend

- Auth: `/api/v1/auth/register/customer`, `/login`, `/refresh-token`, `/logout`, `/forgot-password`, `/reset-password`, `/change-password`, `/send-email-otp`, `/verify-email-otp`, `/me`
- Profile: `GET /api/v1/customer/profile`
- Discovery: `GET /api/v1/restaurants`, `/restaurants/search`, `/restaurants/{id}`, `/restaurants/{id}/menu`, `/restaurants/{id}/operating-hours`
- Favorites: `GET/POST/DELETE /api/v1/customer/favorites...`
- Availability: `GET /api/v1/restaurants/{restaurantId}/availability`
- Reservations: `POST/GET /api/v1/customer/reservations`, `GET/PUT /{id}`, `PUT /{id}/cancel`
- Group: `/api/v1/customer/group-bookings`
- Corporate: `/api/v1/customer/corporate-bookings`
- Food orders: `/api/v1/customer/orders`
- Takeaway: `/api/v1/customer/takeaway/orders`
- DiniTicket: `/api/v1/customer/dinitickets`
- Dining/check-in: `/api/v1/customer/reservations/{id}/check-in/gps`, `/check-in/qr`, `/api/v1/customer/dining-sessions/...`
- Payments: `/api/v1/customer/payments...`, `/api/v1/customer/refunds`
- Wallet/rewards: `/api/v1/customer/wallet`, `/wallet/transactions`, `/rewards`, `/rewards/history`, `/rewards/how-to-earn`, `/rewards/calculate-redemption`, `/rewards/redeem`, `/rewards/claim`
- Reviews: `/api/v1/customer/reviews...`
- Notifications: `/api/v1/customer/notifications...`
- Support: `/api/v1/customer/support/tickets...`
- Coupon validation: `POST /api/v1/customer/coupons/validate`
