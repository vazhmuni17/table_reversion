# V63 Customer DiniTicket Notification Refresh Fix

- Home notification badge refreshes every 15 seconds while Home is active so owner-side DiniTicket status changes appear without restarting the app.
- DiniTicket notifications deep-link to DiniTicket before generic ORDER routing.
- Native OS push notification still depends on Firebase/FCM configuration; this update guarantees in-app notification refresh from the backend notification table.
