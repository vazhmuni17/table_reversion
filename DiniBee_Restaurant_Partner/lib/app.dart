import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';

import 'package:dio/dio.dart';

import 'core/app_routes.dart';
import 'core/network/api_config.dart';
import 'core/app_theme.dart';
import 'core/theme_controller.dart';
import 'core/business_service.dart';
import 'core/owner_navigation_config.dart';
import 'core/owner_notification_service.dart';
import 'features/diniticket/data/diniticket_service.dart';
import 'features/diniticket/presentation/diniticket_dashboard_screen.dart';
import 'features/diniticket/presentation/diniticket_management_screens.dart';
import 'features/diniticket/state/diniticket_provider.dart';
import 'features/onboarding/presentation/restaurant_onboarding_screen.dart';
import 'features/onboarding/presentation/welcome_landing_screen.dart';
import 'features/onboarding/provider/onboarding_provider.dart';
import 'features/restaurant/data/restaurant_operations_service.dart';
import 'features/restaurant/state/restaurant_operations_provider.dart';
import 'features/session/data/owner_auth_api.dart';
import 'features/session/data/owner_session_repository.dart';
import 'features/session/data/owner_session_store.dart';
import 'features/session/state/owner_session_provider.dart';
import 'features/takeaway/data/takeaway_service.dart';
import 'features/takeaway/presentation/takeaway_orders_screen.dart';
import 'features/takeaway/state/takeaway_provider.dart';
import 'screens/analytics/analytics_screen.dart';
import 'screens/auth/approval_status_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/earnings/earnings_screen.dart';
import 'screens/home/dashboard_screen.dart';
import 'screens/menu/add_menu_item_screen.dart';
import 'screens/menu/menu_management_screen.dart';
import 'screens/operations/common_operations_screens.dart';
import 'screens/orders/food_orders_screen.dart';
import 'screens/reservations/reservations_screen.dart';
import 'screens/settings/edit_restaurant_screen.dart';
import 'screens/settings/menu_categories_screen.dart';
import 'screens/settings/profile_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/settings/taxes_screen.dart';
import 'screens/settings/change_password_screen.dart';
import 'screens/settings/security_screen.dart';
import 'screens/settings/takeaway_operations_screen.dart';
import 'screens/settings/diniticket_operations_screen.dart';
import 'screens/tables/table_management_screen.dart';
import 'screens/support/owner_support_screens.dart';
import 'widgets/owner_navigation.dart';

import 'features/settings/data/settings_api.dart' as import_settings_api;
import 'features/settings/state/settings_provider.dart' as import_settings_provider;
import 'features/reports/data/report_api.dart';
import 'features/reports/state/report_provider.dart';
import 'features/finance/data/finance_api.dart';
import 'features/finance/state/finance_provider.dart';
import 'features/corporate/data/corporate_negotiation_service.dart';
import 'features/corporate/state/corporate_negotiation_provider.dart';
import 'screens/corporate/corporate_bookings_screen.dart';

final GlobalKey<NavigatorState> globalNavigatorKey = GlobalKey<NavigatorState>();

Dio _createDio() {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: const <String, dynamic>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  bool refreshing = false;
  Future<String?>? refreshFuture;

  Future<String?> refreshAccessToken() async {
    if (refreshing && refreshFuture != null) return refreshFuture;
    refreshing = true;
    final future = () async {
      try {
        const storage = FlutterSecureStorage();
        final raw = await storage.read(key: 'dinibee_owner_session_v1');
        if (raw == null || raw.isEmpty) return null;
        final decoded = jsonDecode(raw);
        if (decoded is! Map) return null;
        final refreshToken = decoded['refreshToken']?.toString().trim() ?? '';
        if (refreshToken.isEmpty) return null;

        // Use a separate Dio so a refresh request never re-enters this interceptor.
        final authDio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          headers: const {'Accept': 'application/json', 'Content-Type': 'application/json'},
        ));
        final response = await authDio.post<Map<String, dynamic>>(
          '${ApiConfig.baseUrl}/auth/refresh-token',
          data: {'refreshToken': refreshToken},
        );
        final envelope = response.data;
        final data = envelope?['data'];
        if (data is! Map) return null;
        final access = (data['accessToken'] ?? data['token'])?.toString().trim() ?? '';
        final rotatedRefresh = data['refreshToken']?.toString().trim() ?? '';
        if (access.isEmpty) return null;

        final context = globalNavigatorKey.currentContext;
        if (context != null) {
          try {
            await context.read<OwnerSessionProvider>().applyRefreshedTokens(access, rotatedRefresh);
          } catch (_) {
            final updated = Map<String, dynamic>.from(decoded);
            updated['token'] = access;
            if (rotatedRefresh.isNotEmpty) updated['refreshToken'] = rotatedRefresh;
            await storage.write(key: 'dinibee_owner_session_v1', value: jsonEncode(updated));
          }
        }
        return access;
      } catch (_) {
        // Refresh token failed (e.g. 401 Unauthorized / expired on backend).
        // Wipe local storage to stop repeated failing refresh attempts.
        try {
          const storage = FlutterSecureStorage();
          await storage.delete(key: 'dinibee_owner_session_v1');
        } catch (_) {}
        final context = globalNavigatorKey.currentContext;
        if (context != null) {
          try {
            context.read<OwnerSessionProvider>().logout();
          } catch (_) {}
        }
        return null;
      }
    }();
    refreshFuture = future;
    try {
      return await future;
    } finally {
      refreshing = false;
      refreshFuture = null;
    }
  }

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (RequestOptions options, RequestInterceptorHandler handler) async {
      // Always replace a feature service's cached token with the latest session
      // token. This prevents Takeaway/DiniTicket requests from sending an old JWT.
      String? token;
      final context = globalNavigatorKey.currentContext;
      if (context != null) {
        try { token = context.read<OwnerSessionProvider>().token; } catch (_) {}
      }
      if (token == null || token.isEmpty) {
        try {
          const storage = FlutterSecureStorage();
          final value = await storage.read(key: 'dinibee_owner_session_v1');
          if (value != null && value.isNotEmpty) {
            final decoded = jsonDecode(value);
            if (decoded is Map) token = decoded['token']?.toString();
          }
        } catch (_) {}
      }
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      return handler.next(options);
    },
    onError: (DioException error, ErrorInterceptorHandler handler) async {
      final request = error.requestOptions;
      final is401 = error.response?.statusCode == 401;
      final alreadyRetried = request.extra['ownerAuthRetried'] == true;
      final isRefreshCall = request.path.contains('/auth/refresh-token');
      if (is401 && !alreadyRetried && !isRefreshCall) {
        final newToken = await refreshAccessToken();
        if (newToken != null && newToken.isNotEmpty) {
          request.extra['ownerAuthRetried'] = true;
          request.headers['Authorization'] = 'Bearer $newToken';
          try {
            final response = await dio.fetch<dynamic>(request);
            return handler.resolve(response);
          } on DioException catch (retryError) {
            return handler.next(retryError);
          }
        } else {
          // Token refresh failed or session is dead. Cleanly redirect to login.
          globalNavigatorKey.currentState?.pushNamedAndRemoveUntil(
            AppRoutes.login,
            (route) => false,
          );
        }
      }
      return handler.next(error);
    },
  ));

  return dio;
}

class RestaurantOwnerApp extends StatefulWidget {
  const RestaurantOwnerApp({
    this.sessionRepository,
    this.diniTicketService,
    this.takeawayService,
    this.restaurantOperationsService,
    this.themeController,
    super.key,
  });

  final OwnerSessionRepository? sessionRepository;
  final DiniTicketService? diniTicketService;
  final TakeawayService? takeawayService;
  final RestaurantOperationsService? restaurantOperationsService;
  final PartnerThemeController? themeController;

  @override
  State<RestaurantOwnerApp> createState() => _RestaurantOwnerAppState();
}

class _RestaurantOwnerAppState extends State<RestaurantOwnerApp> {
  late final PartnerThemeController _themeController;

  @override
  void initState() {
    super.initState();
    _themeController = widget.themeController ?? PartnerThemeController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      OwnerNotificationService.instance.initialize();
    });
  }

  @override
  void dispose() {
    if (widget.themeController == null) {
      _themeController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repository = widget.sessionRepository ??
        OwnerSessionRepository(
          api: HttpOwnerAuthApi(dio: _createDio()),
          store: SecureOwnerSessionStore(),
        );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(
          value: _themeController,
        ),
        ChangeNotifierProvider(
          create: (_) => OnboardingProvider(
            dio: _createDio(),
            baseUrl: ApiConfig.baseUrl,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => DiniTicketProvider(
            widget.diniTicketService ?? HttpDiniTicketService(dio: _createDio()),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => TakeawayProvider(
            widget.takeawayService ?? HttpTakeawayService(dio: _createDio()),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => RestaurantOperationsProvider(
            widget.restaurantOperationsService ??
                HttpRestaurantOperationsService(dio: _createDio()),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => OwnerSessionProvider(repository),
        ),
        ChangeNotifierProvider(
          create: (_) => import_settings_provider.SettingsProvider(
            import_settings_api.SettingsApi(
              dio: _createDio(),
              baseUrl: ApiConfig.baseUrl,
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ReportProvider(
            ReportApi(
              dio: _createDio(),
              baseUrl: ApiConfig.baseUrl,
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => FinanceProvider(
            FinanceApi(
              dio: _createDio(),
              baseUrl: ApiConfig.baseUrl,
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => CorporateNegotiationProvider(
            CorporateNegotiationPartnerService(_createDio()),
          ),
        ),
      ],
      child: Consumer<PartnerThemeController>(
        builder: (context, themeCtrl, _) {
          return MaterialApp(
            navigatorKey: globalNavigatorKey,
            title: 'DiniBee Restaurant Partner',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeCtrl.themeMode,
            onGenerateRoute: _onGenerateRoute,
            onUnknownRoute: (settings) => MaterialPageRoute<void>(
              builder: (_) => const WelcomeLandingScreen(),
              settings: settings,
            ),
          );
        },
      ),
    );
  }

  Route<void> _onGenerateRoute(RouteSettings settings) {
    final rawRoute = settings.name ?? '/';
    final route = rawRoute.toLowerCase().replaceAll(RegExp(r'/+$'), '');
    final cleanRoute = route.isEmpty ? '/' : route;

    late final Widget page;
    switch (cleanRoute) {
      case '/':
        page = const _StartupGate();
        break;
      case '/welcome':
        page = const WelcomeLandingScreen();
        break;
      case '/login':
      case '/auth':
        page = const LoginScreen();
        break;
      case '/onboarding':
      case '/register':
      case '/signup':
        page = const RestaurantOnboardingScreen();
        break;
      case '/account-status':
        page = const _ApprovedAccess(
          allowUnapproved: true,
          child: ApprovalStatusScreen(),
        );
        break;
      case '/dashboard':
      case '/home':
        page = const _ApprovedAccess(
          child: OwnerShell(initialModule: OwnerModule.home),
        );
        break;
      case '/food-orders':
      case '/orders':
        page = const _ApprovedAccess(
          requiredService: BusinessService.dineIn,
          child: OwnerShell(initialModule: OwnerModule.foodOrders),
        );
        break;
      case '/reservations':
        page = const _ApprovedAccess(
          requiredService: BusinessService.dineIn,
          child: OwnerShell(initialModule: OwnerModule.reservations),
        );
        break;
      case '/corporate-bookings':
      case '/corporate':
        page = const _ApprovedAccess(
          requiredService: BusinessService.dineIn,
          child: CorporateBookingsScreen(),
        );
        break;
      case '/diniticket':
        page = const _ApprovedAccess(
          requiredService: BusinessService.diniTicket,
          child: OwnerShell(initialModule: OwnerModule.diniTicket),
        );
        break;
      case '/tables':
      case '/table-management':
        page = const _ApprovedAccess(
          requiredService: BusinessService.dineIn,
          child: Scaffold(
            body: SafeArea(child: TableManagementScreen()),
          ),
        );
        break;
      case '/diniticket/orders':
        page = const _ApprovedAccess(
          requiredService: BusinessService.diniTicket,
          child: _DiniTicketRoute(
            child: DiniTicketOrdersScreen(onRootSelected: _ignoreTab),
          ),
        );
        break;
      case '/diniticket/live-queue':
        page = const _ApprovedAccess(
          requiredService: BusinessService.diniTicket,
          child: _DiniTicketRoute(
            child: DiniTicketLiveQueueScreen(onRootSelected: _ignoreTab),
          ),
        );
        break;
      case '/diniticket/menu':
        page = const _ApprovedAccess(
          requiredService: BusinessService.diniTicket,
          child: _DiniTicketRoute(
            child: DiniTicketMenuScreen(onRootSelected: _ignoreTab),
          ),
        );
        break;
      case '/diniticket/settings':
        page = const _ApprovedAccess(
          requiredService: BusinessService.diniTicket,
          child: _DiniTicketRoute(
            child: DiniTicketSettingsScreen(onRootSelected: _ignoreTab),
          ),
        );
        break;
      case '/diniticket/history':
        page = const _ApprovedAccess(
          requiredService: BusinessService.diniTicket,
          child: _DiniTicketRoute(
            child: DiniTicketHistoryScreen(onRootSelected: _ignoreTab),
          ),
        );
        break;
      case '/takeaway':
      case '/takeaway-orders':
      case '/takeaway/on-the-way':
        page = const _ApprovedAccess(
          requiredService: BusinessService.takeaway,
          child: OwnerShell(initialModule: OwnerModule.takeaway),
        );
        break;
      case '/menu':
      case '/menu/management':
        page = const _ApprovedAccess(
          child: OwnerShell(initialModule: OwnerModule.menu),
        );
        break;
      case '/menu/add':
        page = const _ApprovedAccess(
          requiredService: BusinessService.dineIn,
          child: Scaffold(
            body: SafeArea(
              child: AddMenuItemScreen(onRootSelected: _ignoreTab),
            ),
          ),
        );
        break;
      case '/menu/categories':
        page = const _ApprovedAccess(
          requiredService: BusinessService.dineIn,
          child: Scaffold(
            body: SafeArea(
              child: MenuCategoriesScreen(onRootSelected: _ignoreTab),
            ),
          ),
        );
        break;
      case '/restaurant/edit':
        page = const _ApprovedAccess(
          requiredService: BusinessService.dineIn,
          child: Scaffold(
            body: SafeArea(
              child: EditRestaurantScreen(onRootSelected: _ignoreTab),
            ),
          ),
        );
        break;
      case '/profile':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(
              child: ProfileScreen(onRootSelected: _ignoreTab),
            ),
          ),
        );
        break;
      case '/settings':
        page = const _ApprovedAccess(child: _NamedSettingsPage());
        break;
      case '/analytics':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(
              child: AnalyticsScreen(onRootSelected: _ignoreTab),
            ),
          ),
        );
        break;
      case '/earnings':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(
              child: EarningsScreen(onRootSelected: _ignoreTab),
            ),
          ),
        );
        break;
      case '/customers':
        page = const _ApprovedAccess(
          child: CustomersScreen(onRootSelected: _ignoreTab),
        );
        break;
      case '/payments':
        page = const _ApprovedAccess(
          child: PaymentsScreen(onRootSelected: _ignoreTab),
        );
        break;
      case '/invoices':
        page = const _ApprovedAccess(
          child: InvoicesScreen(onRootSelected: _ignoreTab),
        );
        break;
      case '/notifications':
        page = const _ApprovedAccess(
          child: NotificationsScreen(onRootSelected: _ignoreTab),
        );
        break;
      case '/help-support':
      case '/support':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: OwnerHelpSupportHubScreen()),
          ),
        );
        break;
      case '/support/raise-category':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: RaiseOwnerIssueCategoryScreen()),
          ),
        );
        break;
      case '/support/raise-form':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: RaiseOwnerIssueFormScreen()),
          ),
        );
        break;
      case '/support/raise-review':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: RaiseOwnerIssueReviewScreen()),
          ),
        );
        break;
      case '/support/submitted':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: OwnerIssueSubmittedScreen()),
          ),
        );
        break;
      case '/support/tickets':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: MySupportTicketsScreen()),
          ),
        );
        break;
      case '/support/ticket-details':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: OwnerTicketDetailsScreen()),
          ),
        );
        break;
      case '/support/connecting':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: OwnerConnectingToSupportScreen()),
          ),
        );
        break;
      case '/support/chat':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: OwnerSupportLiveChatScreen()),
          ),
        );
        break;
      case '/support/closed':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: OwnerSupportChatClosedScreen()),
          ),
        );
        break;
      case '/support/live-chat':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: OwnerLiveChatSupportScreen()),
          ),
        );
        break;
      case '/support/email':
        page = const _ApprovedAccess(
          child: Scaffold(
            body: SafeArea(child: OwnerEmailSupportScreen()),
          ),
        );
        break;
      default:
        page = const WelcomeLandingScreen();
        break;
    }

    return MaterialPageRoute<void>(builder: (_) => page, settings: settings);
  }
}

void _ignoreTab(int _) {}

class _StartupGate extends StatelessWidget {
  const _StartupGate();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    if (session.isRestoring) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!session.isAuthenticated) {
      OwnerNotificationService.instance.updateToken(null);
      return const WelcomeLandingScreen();
    }
    OwnerNotificationService.instance.updateToken(session.token);
    if (!session.isApproved) return const ApprovalStatusScreen();
    return const OwnerShell(initialModule: OwnerModule.home);
  }
}

class _ApprovedAccess extends StatelessWidget {
  const _ApprovedAccess({
    required this.child,
    this.requiredService,
    this.allowUnapproved = false,
  });

  final Widget child;
  final BusinessService? requiredService;
  final bool allowUnapproved;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    if (session.isRestoring) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!session.isAuthenticated) return const LoginScreen();
    if (allowUnapproved && session.isApproved) {
      return const OwnerShell(initialModule: OwnerModule.home);
    }
    if (!session.isApproved) {
      return allowUnapproved ? child : const ApprovalStatusScreen();
    }
    if (requiredService != null &&
        !session.services.contains(requiredService)) {
      return const OwnerShell(
        initialModule: OwnerModule.home,
        deniedMessage: 'This service is not enabled for your account.',
      );
    }
    return child;
  }
}

class _NamedSettingsPage extends StatelessWidget {
  const _NamedSettingsPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SettingsScreen(
          onOpenProfile: () => Navigator.pushNamed(context, AppRoutes.profile),
          onOpenEditRestaurant: () =>
              Navigator.pushNamed(context, AppRoutes.editRestaurant),
          onOpenCategories: () =>
              Navigator.pushNamed(context, AppRoutes.menuCategories),
          onOpenAnalytics: () =>
              Navigator.pushNamed(context, AppRoutes.analytics),
          onOpenEarnings: () =>
              Navigator.pushNamed(context, AppRoutes.earnings),
          onOpenTaxes: () =>
              Navigator.pushNamed(context, AppRoutes.taxes),
          onOpenCustomers: () =>
              Navigator.pushNamed(context, AppRoutes.customers),
          onOpenPayments: () =>
              Navigator.pushNamed(context, AppRoutes.payments),
          onOpenInvoices: () =>
              Navigator.pushNamed(context, AppRoutes.invoices),
          onOpenNotifications: () =>
              Navigator.pushNamed(context, AppRoutes.notifications),
          onOpenChangePassword: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ChangePasswordScreen())),
          onOpenSecurity: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SecurityScreen())),
          onOpenTakeawayOperations: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TakeawayOperationsScreen())),
          onOpenDiniTicketOperations: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DiniTicketOperationsScreen())),
          onLogout: () async {
            await context.read<OwnerSessionProvider>().logout();
            if (!context.mounted) return;
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.welcome,
              (route) => false,
            );
          },
        ),
      ),
    );
  }
}

class _DiniTicketRoute extends StatelessWidget {
  const _DiniTicketRoute({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DiniTicketProvider>();
    if (!provider.started) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.read<DiniTicketProvider>().ensureLoaded();
        }
      });
    }
    return child;
  }
}

class OwnerShell extends StatefulWidget {
  const OwnerShell({
    this.initialModule = OwnerModule.home,
    this.deniedMessage,
    super.key,
  });

  final OwnerModule initialModule;
  final String? deniedMessage;

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  late OwnerModule _selectedModule;
  bool _deniedMessageShown = false;

  @override
  void initState() {
    super.initState();
    _selectedModule = widget.initialModule;
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _selectRoot(int index) {
    final items = ownerNavigationItems(
      context.read<OwnerSessionProvider>().services,
    );
    if (!mounted || index < 0 || index >= items.length) return;
    final item = items[index];
    setState(() => _selectedModule = item.module);
    if (kIsWeb) {
      SystemNavigator.routeInformationUpdated(
        uri: Uri(path: item.route),
        replace: true,
      );
    }
  }

  void _selectModule(OwnerModule module) {
    final items = ownerNavigationItems(
      context.read<OwnerSessionProvider>().services,
    );
    final index = items.indexWhere((item) => item.module == module);
    if (index >= 0) _selectRoot(index);
  }

  Future<void> _logout() async {
    final ctx = globalNavigatorKey.currentContext ?? context;
    try {
      // Clear restaurant/media cache before ending the session so the next
      // login always reloads the persisted logo and cover URLs from backend.
      ctx.read<import_settings_provider.SettingsProvider>().resetForLogout();
      ctx.read<DiniTicketProvider>().resetForLogout();
      await ctx.read<OwnerSessionProvider>().logout();
    } catch (_) {}
    globalNavigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppRoutes.welcome,
      (route) => false,
    );
  }

  Widget _screenFor(OwnerModule module) => switch (module) {
        OwnerModule.home => DashboardScreen(
            onOpenReservations: () =>
                _selectModule(OwnerModule.reservations),
            onOpenDiniTicket: () =>
                _selectModule(OwnerModule.diniTicket),
            onOpenTakeaway: () => _selectModule(OwnerModule.takeaway),
            onOpenMenu: () => _selectModule(OwnerModule.menu),
            onOpenTables: () => _open(
              const Scaffold(
                body: SafeArea(child: TableManagementScreen()),
              ),
            ),
            onOpenSettings: () => _open(
              Scaffold(
                body: SafeArea(
                  child: SettingsScreen(
                    onOpenProfile: () =>
                        _open(ProfileScreen(onRootSelected: _selectRoot)),
                    onOpenEditRestaurant: () => _open(
                      EditRestaurantScreen(onRootSelected: _selectRoot),
                    ),
                    onOpenCategories: () => _open(
                      MenuCategoriesScreen(onRootSelected: _selectRoot),
                    ),
                    onOpenAnalytics: () =>
                        _open(AnalyticsScreen(onRootSelected: _selectRoot)),
                    onOpenEarnings: () =>
                        _open(EarningsScreen(onRootSelected: _selectRoot)),
                    onOpenTaxes: () =>
                        _open(TaxesScreen(onRootSelected: _selectRoot)),
                    onOpenCustomers: () =>
                        _open(CustomersScreen(onRootSelected: _selectRoot)),
                    onOpenPayments: () =>
                        _open(PaymentsScreen(onRootSelected: _selectRoot)),
                    onOpenInvoices: () =>
                        _open(InvoicesScreen(onRootSelected: _selectRoot)),
                    onOpenNotifications: () =>
                        _open(NotificationsScreen(onRootSelected: _selectRoot)),
                    onOpenChangePassword: () => _open(const ChangePasswordScreen()),
                    onOpenSecurity: () => _open(const SecurityScreen()),
                    onOpenTakeawayOperations: () => _open(const TakeawayOperationsScreen()),
                    onOpenDiniTicketOperations: () => _open(const DiniTicketOperationsScreen()),
                    onLogout: _logout,
                  ),
                ),
              ),
            ),
            onOpenFoodOrders: () =>
                _selectModule(OwnerModule.foodOrders),
            onOpenAnalytics: () =>
                _open(AnalyticsScreen(onRootSelected: _selectRoot)),
            onOpenEarnings: () =>
                _open(EarningsScreen(onRootSelected: _selectRoot)),
            onOpenCustomers: () =>
                _open(CustomersScreen(onRootSelected: _selectRoot)),
            onOpenPayments: () =>
                _open(PaymentsScreen(onRootSelected: _selectRoot)),
            onOpenInvoices: () =>
                _open(InvoicesScreen(onRootSelected: _selectRoot)),
            onOpenNotifications: () =>
                _open(NotificationsScreen(onRootSelected: _selectRoot)),
          ),
        OwnerModule.menu => MenuManagementScreen(
            onAddItem: () =>
                _open(AddMenuItemScreen(onRootSelected: _selectRoot)),
            onOpenCategories: () => _open(
              MenuCategoriesScreen(onRootSelected: _selectRoot),
            ),
          ),
        OwnerModule.foodOrders =>
          FoodOrdersScreen(onRootSelected: _selectRoot),
        OwnerModule.diniTicket =>
          DiniTicketDashboardScreen(onRootSelected: _selectRoot),
        OwnerModule.takeaway =>
          TakeawayOrdersScreen(onRootSelected: _selectRoot),
        OwnerModule.reservations =>
          ReservationsScreen(onRootSelected: _selectRoot),
      };

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    final items = ownerNavigationItems(session.services);
    final requestedIndex = items.indexWhere(
      (item) => item.module == _selectedModule,
    );
    final selectedIndex = requestedIndex < 0 ? 0 : requestedIndex;

    if (widget.deniedMessage != null && !_deniedMessageShown) {
      _deniedMessageShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.deniedMessage!)),
        );
      });
    }

    final pages = items
        .map((item) => _screenFor(item.module))
        .toList(growable: false);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: selectedIndex, children: pages),
      ),
      bottomNavigationBar: OwnerBottomNavigation(
        items: items,
        currentIndex: selectedIndex,
        onSelected: _selectRoot,
      ),
    );
  }
}
