import 'package:flutter/widgets.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const signUp = '/sign-up';
  static const cuisines = '/cuisines';
  static const home = '/home';
  static const restaurants = '/restaurants';
  static const favorites = '/favorites';
  static const restaurantDetail = '/restaurant-detail';
  static const seatSelection = '/booking/seats';
  static const bookingDateTime = '/booking/date-time';
  static const bookingGuests = '/booking/guests';
  static const bookingTable = '/booking/table';
  static const preOrder = '/booking/pre-order';
  static const confirmBooking = '/booking/confirm';
  static const bookingConfirmed = '/booking/confirmed';
  static const myBookings = '/bookings';
  static const bookingDetails = '/bookings/details';
  static const reservationStatus = '/bookings/status';
  static const checkIn = '/bookings/check-in';
  static const profile = '/profile';
  static const offers = '/offers';
  static const notifications = '/notifications';
  static const waitlist = '/waitlist';
  static const takeaway = '/takeaway';
  static const takeawayMenu = '/takeaway/menu';
  static const takeawayCart = '/takeaway/cart';
  static const takeawayCheckout = '/takeaway/checkout';
  static const takeawayConfirmOrder = '/takeaway/confirm-order';
  static const takeawayOrderConfirmed = '/takeaway/order-confirmed';
  static const takeawayOrderStatus = '/takeaway/order-status';
  static const bookingCompleted = '/loyalty/booking-completed';
  static const rateReview = '/loyalty/rate-review';
  static const reviewSuccess = '/loyalty/review-success';
  static const loyaltyDashboard = '/loyalty/dashboard';
  static const pointsHistory = '/loyalty/points-history';
  static const howToEarnPoints = '/loyalty/how-to-earn';
  static const dineTicket = '/dine-ticket';
  static const vipMembership = '/vip-membership';
  static const paymentMethods = '/payment-methods';
  static const takeawayOnTheWay = '/takeaway/on-the-way';
  static const takeawayRouteRestaurants = '/takeaway/route-restaurants';
  static const takeawayOrderDetails = '/takeaway/order-details';

  // Service Architecture Routes
  static const bookingType = '/dine-in/booking-type';
  static const takeawayType = '/takeaway/type';

  // Group Booking Routes
  static const groupBookingCreate = '/group-booking/create';
  static const groupBookingInvite = '/group-booking/invite';
  static const groupBookingJoin = '/group-booking/join';
  static const groupBookingMenu = '/group-booking/menu';
  static const groupBookingMyOrder = '/group-booking/my-order';
  static const groupBookingGroupOrder = '/group-booking/group-order';
  static const groupBookingPayment = '/group-booking/payment';
  static const groupBookingConfirmed = '/group-booking/confirmed';

  // Corporate Booking Routes
  static const corporateBooking = '/corporate-booking';
  static const corporateBookingCreate = '/corporate-booking/create';
  static const myCorporateBookings = '/corporate-booking/my-bookings';
  static const corporateBookingParticipants = '/corporate-booking/participants';
  static const corporateBookingMenu = '/corporate-booking/menu';
  static const corporateBookingCombined = '/corporate-booking/combined';
  static const corporateBookingBilling = '/corporate-booking/billing';
  static const corporateBookingInvoice = '/corporate-booking/invoice';
  static const corporateBookingRecurring = '/corporate-booking/recurring';

  // Support & Help Ticket Routes
  static const raiseIssueCategory = '/support/raise-issue-category';
  static const raiseIssueForm = '/support/raise-issue-form';
  static const supportTicketSubmitted = '/support/ticket-submitted';
  static const supportTicketDetails = '/support/ticket-details';
  static const connectingToSupport = '/support/connecting';
  static const supportLiveChat = '/support/live-chat';
  static const supportChatClosed = '/support/chat-closed';

  // --- Deep-Link & Group Invite Helpers ---

  /// Stores a pending group invite code (e.g. "GRP4") when a friend clicks
  /// an invite link while logged out, so login can redirect back automatically.
  static String? pendingGroupInviteCode;

  /// Strips scheme, host ("https://dinibee.tech"), and query string ("?code=GRP4")
  /// so "/group-booking/join?code=GRP4" resolves cleanly to "/group-booking/join".
  static String normalizePath(String? rawRoute) {
    if (rawRoute == null || rawRoute.trim().isEmpty) return splash;
    final uri = Uri.tryParse(rawRoute.trim());
    if (uri != null && uri.path.isNotEmpty) {
      return uri.path;
    }
    return rawRoute.split('?').first;
  }

  /// Returns true if the incoming route or URL targets the Group Booking Join screen.
  static bool isGroupBookingJoin(String? rawRoute) {
    return normalizePath(rawRoute) == groupBookingJoin;
  }

  /// Extracts the group invite code from either:
  /// 1. Route URI query parameters (?code=GRP4 or ?inviteCode=GRP4)
  /// 2. Navigator RouteSettings.arguments (String or Map)
  /// 3. Saved [pendingGroupInviteCode]
  static String? resolveGroupInviteCode(RouteSettings settings) {
    final rawName = settings.name;
    if (rawName != null && rawName.isNotEmpty) {
      final uri = Uri.tryParse(rawName);
      final queryCode =
          uri?.queryParameters['code'] ?? uri?.queryParameters['inviteCode'];
      if (queryCode != null && queryCode.trim().isNotEmpty) {
        return queryCode.trim().toUpperCase();
      }
    }

    final args = settings.arguments;
    if (args is String && args.trim().isNotEmpty) {
      return args.trim().toUpperCase();
    }
    if (args is Map) {
      final mapCode = args['code'] ?? args['inviteCode'] ?? args['groupCode'];
      if (mapCode != null && mapCode.toString().trim().isNotEmpty) {
        return mapCode.toString().trim().toUpperCase();
      }
    }

    if (pendingGroupInviteCode != null &&
        pendingGroupInviteCode!.trim().isNotEmpty) {
      return pendingGroupInviteCode!.trim().toUpperCase();
    }

    return null;
  }

  /// Clears and returns the saved invite code once the user finishes logging in.
  static String? consumePendingGroupInviteCode() {
    final code = pendingGroupInviteCode;
    pendingGroupInviteCode = null;
    return code;
  }

  /// Generates the canonical shareable invite URL for a group booking code.
  static String buildGroupInviteUrl(String code) {
    final cleanCode = code.trim().toUpperCase();
    final encoded = Uri.encodeComponent(cleanCode);
    return encoded.isEmpty
        ? 'https://play.google.com/store/apps/details?id=tech.dinibee.customer'
        : 'https://play.google.com/store/apps/details?id=tech.dinibee.customer&referrer=code%3D$encoded';
  }
}