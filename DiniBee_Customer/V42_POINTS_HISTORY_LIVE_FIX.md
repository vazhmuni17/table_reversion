# v42 Points History live-data fix

- Points History now loads `/api/v1/customer/rewards/history?page=0&size=100` from the backend.
- Server reward transactions survive logout/login and refresh.
- All/Earned/Redeemed filters operate on live backend rows.
- The screen refreshes rewards/history when opened.
- Pure wallet-money rows with no reward points are not shown in the points-only history.
