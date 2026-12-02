import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_routes.dart';
import 'core/app_theme.dart';
import 'core/theme_controller.dart';
import 'screens/auth_screens.dart';
import 'screens/booking_flow_screens.dart';
import 'screens/bookings_screens.dart';
import 'screens/discovery_screens.dart';
import 'screens/offers_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/dineticket_screen.dart';
import 'screens/vip_membership_screen.dart';
import 'screens/payment_methods_screen.dart';
import 'screens/restaurant_detail_screen.dart';
import 'screens/takeaway_screens.dart';
import 'screens/booking_type_screen.dart';
import 'screens/group_booking_screens.dart';
import 'screens/corporate_booking_screens.dart';
import 'screens/takeaway_type_screen.dart';
import 'screens/customer_support_screens.dart';
import 'core/app_notification_service.dart';

import 'data/models.dart';
import 'features/loyalty/presentation/booking_completed_screen.dart';
import 'features/loyalty/presentation/how_to_earn_points_screen.dart';
import 'features/loyalty/presentation/loyalty_dashboard_screen.dart';
import 'features/loyalty/presentation/points_history_screen.dart';
import 'features/loyalty/presentation/rate_review_screen.dart';
import 'features/loyalty/presentation/review_success_screen.dart';
import 'features/loyalty/provider/loyalty_provider.dart';

final GlobalKey<NavigatorState> globalNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> globalScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Holds any incoming group booking invite code (e.g. "GRP4") across cold-start
/// initialization and login flows so deep links are never lost.
class GroupInviteDeepLinkStore {
  static const String _prefsKey = 'dinibee_pending_group_invite_code';
  static String? _memoryCode;

  static String? extractCodeFromRaw(String? rawUrlOrRoute) {
    if (rawUrlOrRoute == null || rawUrlOrRoute.trim().isEmpty) return null;
    final trimmed = rawUrlOrRoute.trim();

    // 1. Check for referrer=code%3D... or referrer=code=...
    final referrerMatch = RegExp(r'referrer=(?:code%3D|code=)([^&#\s]+)', caseSensitive: false).firstMatch(trimmed);
    if (referrerMatch != null && referrerMatch.group(1) != null) {
      final val = Uri.decodeComponent(referrerMatch.group(1)!).trim();
      if (val.isNotEmpty) return val.toUpperCase();
    }

    // 2. Direct query parameter matching (code=..., inviteCode=...)
    final match = RegExp(r'[?&#](?:code|inviteCode)=([^&#\s]+)', caseSensitive: false).firstMatch(trimmed);
    if (match != null && match.group(1) != null) {
      final val = Uri.decodeComponent(match.group(1)!).trim();
      if (val.isNotEmpty) return val.toUpperCase();
    }

    // 3. Uri query parsing
    final uri = Uri.tryParse(trimmed);
    if (uri != null) {
      final code = uri.queryParameters['code'] ?? uri.queryParameters['inviteCode'];
      if (code != null && code.trim().isNotEmpty) {
        return code.trim().toUpperCase();
      }
      final ref = uri.queryParameters['referrer'];
      if (ref != null && ref.contains('code=')) {
        final refUri = Uri.tryParse('http://dummy?$ref');
        final refCode = refUri?.queryParameters['code'];
        if (refCode != null && refCode.trim().isNotEmpty) {
          return refCode.trim().toUpperCase();
        }
      }
      if (uri.fragment.isNotEmpty) {
        final fragUri = Uri.tryParse(
          uri.fragment.startsWith('/') ? uri.fragment : '/${uri.fragment}',
        );
        final fragCode = fragUri?.queryParameters['code'] ?? fragUri?.queryParameters['inviteCode'];
        if (fragCode != null && fragCode.trim().isNotEmpty) {
          return fragCode.trim().toUpperCase();
        }
      }
    }

    // 4. Bare alphanumeric invite code (e.g. GRP-4821 or 4-64 chars)
    if (RegExp(r'^[A-Za-z0-9_-]{4,64}$').hasMatch(trimmed) &&
        !trimmed.contains('/') &&
        !trimmed.contains('.')) {
      return trimmed.toUpperCase();
    }

    return null;
  }

  static Future<void> savePendingCode(String? code) async {
    if (code == null || code.trim().isEmpty) return;
    final clean = code.trim().toUpperCase();
    _memoryCode = clean;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, clean);
    } catch (_) {}
  }

  static Future<String?> peekPendingCode() async {
    if (_memoryCode != null && _memoryCode!.isNotEmpty) {
      return _memoryCode;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && saved.trim().isNotEmpty) {
        _memoryCode = saved.trim().toUpperCase();
        return _memoryCode;
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> consumePendingCode() async {
    final code = await peekPendingCode();
    _memoryCode = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {}
    return code;
  }
}

class BookEatApp extends StatefulWidget {
  const BookEatApp({required this.themeController, super.key});

  final ThemeController themeController;

  @override
  State<BookEatApp> createState() => _BookEatAppState();
}

class _BookEatAppState extends State<BookEatApp> with WidgetsBindingObserver {
  late final LoyaltyProvider _loyaltyProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loyaltyProvider = LoyaltyProvider();
    CustomerNotificationService.instance.initialize();

    // Capture cold-start deep link (e.g. https://dinibee.tech/group-booking/join?code=GRP4)
    final initialRouteName = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    final initialGroupCode = GroupInviteDeepLinkStore.extractCodeFromRaw(initialRouteName);
    if (initialGroupCode != null) {
      GroupInviteDeepLinkStore.savePendingCode(initialGroupCode);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    CustomerNotificationService.instance.stopPolling();
    _loyaltyProvider.dispose();
    super.dispose();
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async {
    final uri = routeInformation.uri;
    final fullUriString = uri.toString();

    if (uri.path.contains('/group-booking/join') || fullUriString.contains('group-booking/join')) {
      final code = GroupInviteDeepLinkStore.extractCodeFromRaw(fullUriString) ??
          uri.queryParameters['code'] ??
          uri.queryParameters['inviteCode'];

      if (code != null && code.trim().isNotEmpty) {
        await GroupInviteDeepLinkStore.savePendingCode(code);
      }

      final nav = globalNavigatorKey.currentState;
      if (nav != null) {
        final prefs = await SharedPreferences.getInstance();
        final access = prefs.getString('bookeat_customer_jwt') ?? '';
        final refresh = prefs.getString('bookeat_customer_refresh_token') ?? '';

        if (access.isNotEmpty || refresh.isNotEmpty) {
          final resolvedCode = await GroupInviteDeepLinkStore.consumePendingCode() ?? code;
          nav.pushNamed(
            AppRoutes.groupBookingJoin,
            arguments: resolvedCode,
          );
        } else {
          // Friend is not logged in yet: keep code saved and route to LoginScreen
          nav.pushNamed(AppRoutes.login);
        }
      }
      return true;
    }

    return super.didPushRouteInformation(routeInformation);
  }

  @override
  Widget build(BuildContext context) {
    return LoyaltyScope(
      notifier: _loyaltyProvider,
      child: ThemeScope(
        controller: widget.themeController,
        child: AnimatedBuilder(
          animation: widget.themeController,
          builder: (context, _) {
            return MaterialApp(
              navigatorKey: globalNavigatorKey,
              scaffoldMessengerKey: globalScaffoldMessengerKey,
              title: 'DiniBee',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: widget.themeController.themeMode,
              initialRoute: AppRoutes.splash,
              onGenerateInitialRoutes: (String initialRoute) {
                // Always start through _CustomerSessionEntry so JWT session restoration
                // runs first and then opens any pending group invite link cleanly.
                final coldCode = GroupInviteDeepLinkStore.extractCodeFromRaw(initialRoute);
                if (coldCode != null) {
                  GroupInviteDeepLinkStore.savePendingCode(coldCode);
                }
                return <Route<dynamic>>[
                  MaterialPageRoute(
                    builder: (_) => const _CustomerSessionEntry(),
                    settings: const RouteSettings(name: AppRoutes.splash),
                  ),
                ];
              },
              onGenerateRoute: (settings) {
                final name = settings.name ?? '';
                final uri = Uri.tryParse(name);
                final normalizedPath = (uri != null && uri.path.isNotEmpty)
                    ? uri.path
                    : name.split('?').first;

                if (normalizedPath == AppRoutes.restaurantDetail ||
                    normalizedPath.startsWith('/restaurant-detail')) {
                  final id = uri?.queryParameters['id'] ??
                      (settings.arguments is String ? settings.arguments as String : null);
                  final rest = settings.arguments is Restaurant
                      ? settings.arguments as Restaurant
                      : null;
                  return MaterialPageRoute(
                    builder: (_) => RestaurantDetailScreen(
                      initialRestaurant: rest,
                      restaurantId: id,
                    ),
                    settings: settings,
                  );
                }

                if (normalizedPath == AppRoutes.groupBookingJoin ||
                    normalizedPath.startsWith('/group-booking/join') ||
                    name.contains('group-booking/join')) {
                  String? code = uri?.queryParameters['code'] ??
                      uri?.queryParameters['inviteCode'] ??
                      GroupInviteDeepLinkStore.extractCodeFromRaw(name);

                  if (code == null || code.trim().isEmpty) {
                    if (settings.arguments is String) {
                      code = settings.arguments as String;
                    } else if (settings.arguments is Map) {
                      final map = settings.arguments as Map;
                      code = (map['code'] ?? map['inviteCode'] ?? map['groupCode'])?.toString();
                    }
                  }

                  return MaterialPageRoute(
                    builder: (_) => GroupGuestJoinScreen(
                      inviteCode: code?.trim().toUpperCase(),
                    ),
                    settings: settings,
                  );
                }

                return null;
              },
              routes: <String, WidgetBuilder>{
                AppRoutes.splash: (_) => const _CustomerSessionEntry(),
                AppRoutes.login: (_) => const LoginScreen(),
                AppRoutes.signUp: (_) => const SignUpScreen(),
                AppRoutes.cuisines: (_) => const CuisineSelectionScreen(),
                AppRoutes.home: (_) => const HomeScreen(),
                AppRoutes.restaurants: (_) => const RestaurantListScreen(),
                AppRoutes.favorites: (_) => const FavoritesScreen(),
                // Note: AppRoutes.restaurantDetail and AppRoutes.groupBookingJoin
                // are handled in onGenerateRoute above so query params & arguments are preserved.
                AppRoutes.seatSelection: (_) => const BookingDateTimeScreen(),
                AppRoutes.offers: (_) => const OffersScreen(),
                AppRoutes.notifications: (_) => const NotificationsScreen(),
                AppRoutes.waitlist: (_) => const WaitlistScreen(),
                AppRoutes.bookingDateTime: (_) => const BookingDateTimeScreen(),
                AppRoutes.bookingGuests: (_) => const BookingGuestsScreen(),
                AppRoutes.bookingTable: (_) => const ChooseTableScreen(),
                AppRoutes.preOrder: (_) => const PreOrderScreen(),
                AppRoutes.confirmBooking: (_) => const ConfirmBookingScreen(),
                AppRoutes.bookingConfirmed: (_) => const BookingConfirmedScreen(),
                AppRoutes.myBookings: (_) => const MyBookingsScreen(),
                AppRoutes.bookingDetails: (_) => const BookingDetailsScreen(),
                AppRoutes.reservationStatus: (_) =>
                    const ReservationStatusScreen(),
                AppRoutes.checkIn: (_) => const ReservationCheckInScreen(),
                AppRoutes.profile: (_) => const ProfileScreen(),
                AppRoutes.takeaway: (_) => const TakeawayDiscoveryScreen(),
                AppRoutes.takeawayMenu: (_) => const TakeawayMenuScreen(),
                AppRoutes.takeawayCart: (_) => const TakeawayCartScreen(),
                AppRoutes.takeawayCheckout: (_) => const TakeawayCheckoutScreen(),
                AppRoutes.takeawayConfirmOrder: (_) => const TakeawayConfirmOrderScreen(),
                AppRoutes.takeawayOrderConfirmed: (_) => const TakeawayOrderConfirmedScreen(),
                AppRoutes.takeawayOrderStatus: (_) => const TakeawayOrderStatusScreen(),
                AppRoutes.takeawayOnTheWay: (_) => const TakeawayOnTheWayScreen(),
                AppRoutes.takeawayRouteRestaurants: (_) => const TakeawayRouteRestaurantsScreen(),
                AppRoutes.takeawayOrderDetails: (_) => const TakeawayOrderDetailsScreen(),
                AppRoutes.bookingCompleted: (_) => const BookingCompletedScreen(),
                '/booking/completed': (_) => const BookingCompletedScreen(),
                '/booking/complated': (_) => const BookingCompletedScreen(),
                AppRoutes.rateReview: (_) => const RateReviewScreen(),
                AppRoutes.reviewSuccess: (_) => const ReviewSuccessScreen(),
                AppRoutes.loyaltyDashboard: (_) => const LoyaltyDashboardScreen(),
                AppRoutes.pointsHistory: (_) => const PointsHistoryScreen(),
                AppRoutes.howToEarnPoints: (_) => const HowToEarnPointsScreen(),
                AppRoutes.dineTicket: (_) => const DineTicketScreen(),
                AppRoutes.vipMembership: (_) => const VipMembershipScreen(),
                AppRoutes.paymentMethods: (_) => const PaymentMethodsScreen(),

                // Service Architecture Routes
                AppRoutes.bookingType: (_) => const BookingTypeSelectionScreen(),
                AppRoutes.takeawayType: (_) => const TakeawayTypeSelectionScreen(),
                AppRoutes.groupBookingCreate: (_) => const CreateGroupBookingScreen(),
                AppRoutes.groupBookingInvite: (_) => const GroupInviteScreen(),
                AppRoutes.groupBookingMenu: (_) => const GroupGuestMenuScreen(),
                AppRoutes.groupBookingMyOrder: (_) => const IndividualGuestCartScreen(),
                AppRoutes.groupBookingGroupOrder: (_) => const GroupCombinedOrderScreen(),
                AppRoutes.groupBookingPayment: (_) => const GroupPaymentScreen(),
                AppRoutes.groupBookingConfirmed: (_) => const GroupBookingConfirmedScreen(),
                AppRoutes.corporateBooking: (_) => const CreateCorporateBookingScreen(),
                AppRoutes.corporateBookingCreate: (_) => const CreateCorporateBookingScreen(),
                AppRoutes.myCorporateBookings: (_) => const MyCorporateBookingsScreen(),

                // Support & Help Ticket Routes
                AppRoutes.raiseIssueCategory: (_) => const RaiseIssueCategoryScreen(),
                AppRoutes.raiseIssueForm: (_) => const RaiseIssueFormScreen(),
                AppRoutes.supportTicketSubmitted: (_) => const IssueSubmittedScreen(),
                AppRoutes.supportTicketDetails: (_) => const SupportTicketDetailScreen(),
                AppRoutes.connectingToSupport: (_) => const ConnectingToSupportScreen(),
                AppRoutes.supportLiveChat: (_) => const SupportLiveChatScreen(),
                AppRoutes.supportChatClosed: (_) => const ChatClosedScreen(),
              },
            );
          },
        ),
      ),
    );
  }
}

// Preserve a previously authenticated customer's session across APK restarts.
// A 401 from the backend is handled by ApiClient's refresh-token interceptor.
class _CustomerSessionEntry extends StatefulWidget {
  const _CustomerSessionEntry();
  @override
  State<_CustomerSessionEntry> createState() => _CustomerSessionEntryState();
}

class _CustomerSessionEntryState extends State<_CustomerSessionEntry> {
  bool _checking = true;
  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    // 1. Check if launched via web/deep link to a group booking invite (?code=GRP4)
    final baseGroupCode = GroupInviteDeepLinkStore.extractCodeFromRaw(Uri.base.toString()) ??
        GroupInviteDeepLinkStore.extractCodeFromRaw(
          WidgetsBinding.instance.platformDispatcher.defaultRouteName,
        );
    if (baseGroupCode != null) {
      await GroupInviteDeepLinkStore.savePendingCode(baseGroupCode);
    }

    // 2. If opened via deep link to a restaurant e.g. #/restaurant-detail?id=xxx
    final fragment = Uri.base.fragment;
    final baseUri = Uri.tryParse(fragment.startsWith('/') ? fragment : '/$fragment');
    final isRestaurantDetail = fragment.contains('restaurant-detail') ||
        Uri.base.path.contains('restaurant-detail') ||
        Uri.base.queryParameters.containsKey('id') ||
        (baseUri != null && baseUri.queryParameters.containsKey('id'));

    if (isRestaurantDetail) {
      String? restId = Uri.base.queryParameters['id'];
      if (restId == null || restId.isEmpty) {
        restId = baseUri?.queryParameters['id'];
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.restaurantDetail,
        arguments: restId,
      );
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final access = prefs.getString('bookeat_customer_jwt') ?? '';
      final refresh = prefs.getString('bookeat_customer_refresh_token') ?? '';
      if (!mounted) return;

      if (access.isNotEmpty || refresh.isNotEmpty) {
        final pendingGroupCode = await GroupInviteDeepLinkStore.consumePendingCode();
        if (!mounted) return;
        Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
        if (pendingGroupCode != null && pendingGroupCode.isNotEmpty) {
          if (!mounted) return;
          Navigator.of(context).pushNamed(
            AppRoutes.groupBookingJoin,
            arguments: pendingGroupCode,
          );
        }
        return;
      } else {
        // User is not logged in yet, but opened a group invite link:
        // go directly to LoginScreen while keeping pendingGroupCode in SharedPreferences.
        final pendingGroupCode = await GroupInviteDeepLinkStore.peekPendingCode();
        if (!mounted) return;
        if (pendingGroupCode != null && pendingGroupCode.isNotEmpty) {
          Navigator.of(context).pushReplacementNamed(AppRoutes.login);
          return;
        }
      }
    } catch (_) {
      // On a storage failure, allow normal login rather than trapping the app.
    }
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) => _checking
      ? const Scaffold(body: Center(child: CircularProgressIndicator()))
      : const WelcomeScreen();
}