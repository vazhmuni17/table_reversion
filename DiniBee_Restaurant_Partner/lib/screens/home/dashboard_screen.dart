import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/finance/presentation/pay_bills_screen.dart';
import '../../features/diniticket/state/diniticket_provider.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/settings/state/settings_provider.dart';
import '../../features/takeaway/models/takeaway_models.dart';
import '../../features/takeaway/state/takeaway_provider.dart';
import '../../features/reports/state/report_provider.dart';
import '../../models/app_models.dart';
import '../../widgets/ui_components.dart';
import '../../core/owner_notification_service.dart';
import '../../features/corporate/state/corporate_negotiation_provider.dart';
import '../corporate/corporate_bookings_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    required this.onOpenReservations,
    required this.onOpenDiniTicket,
    required this.onOpenTakeaway,
    required this.onOpenMenu,
    required this.onOpenTables,
    required this.onOpenSettings,
    required this.onOpenFoodOrders,
    required this.onOpenAnalytics,
    required this.onOpenEarnings,
    required this.onOpenCustomers,
    required this.onOpenPayments,
    required this.onOpenInvoices,
    required this.onOpenNotifications,
    super.key,
  });

  final VoidCallback onOpenReservations;
  final VoidCallback onOpenDiniTicket;
  final VoidCallback onOpenTakeaway;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenTables;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenFoodOrders;
  final VoidCallback onOpenAnalytics;
  final VoidCallback onOpenEarnings;
  final VoidCallback onOpenCustomers;
  final VoidCallback onOpenPayments;
  final VoidCallback onOpenInvoices;
  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    final restaurant = context.watch<RestaurantOperationsProvider>();
    final diniTicket = context.watch<DiniTicketProvider>();
    final takeaway = context.watch<TakeawayProvider>();
    final report = context.watch<ReportProvider>();
    final settings = context.watch<SettingsProvider>();

    if (session.isAuthenticated && session.hasRestaurant &&
        settings.loadedRestaurantId != session.session!.restaurantId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.read<SettingsProvider>().loadSettings(
          token: session.token!,
          restaurantId: session.session!.restaurantId,
        );
      });
    }

    if (!restaurant.started) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        if (session.isAuthenticated && session.hasRestaurant) {
          final restaurantId = session.session!.restaurantId.toString();
          context.read<RestaurantOperationsProvider>().updateContext(
            session.token!,
            restaurantId,
          );
        }
        context.read<RestaurantOperationsProvider>().ensureLoaded();
        
        if (session.isAuthenticated && session.hasRestaurant) {
          context.read<ReportProvider>().updateContext(
            session.token!, 
            session.session!.restaurantId,
          );
          if (!context.read<ReportProvider>().isLoading && !context.read<ReportProvider>().hasLoaded) {
            context.read<ReportProvider>().loadReports();
          }
        }
      });
    }
    if (session.isAuthenticated && session.hasRestaurant && !diniTicket.started) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          if (session.isAuthenticated && session.hasRestaurant) {
            context.read<DiniTicketProvider>().updateContext(
              session.token!,
              session.session!.restaurantId,
            );
          }
          context.read<DiniTicketProvider>().ensureLoaded();
        }
      });
    }
    if (session.hasTakeaway) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || !session.isAuthenticated || !session.hasRestaurant) return;
        final provider = context.read<TakeawayProvider>();
        provider.updateContext(session.token!, session.session!.restaurantId);
        provider.ensureLoaded();
      });
    }
    if (session.isAuthenticated && session.hasRestaurant) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.read<CorporateNegotiationProvider>().updateContext(
          session.token,
          session.session?.restaurantId,
        );
      });
    }

    return PageFrame(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueListenableBuilder<int>(
            valueListenable: OwnerNotificationService.instance.unreadCount,
            builder: (context, count, _) => _DashboardHeader(
              restaurantName: session.session?.restaurantName,
              notificationCount: count,
              onOpenNotifications: onOpenNotifications,
              onOpenSettings: onOpenSettings,
            ),
          ),
          const EmptySpace(18),
          if (session.hasRestaurant) ...[
            const SectionHeader(title: 'Restaurant / Dine-In'),
            const SizedBox(height: 7),
            _ResponsiveCardGrid(
              children: [
                MetricCard(
                  icon: Icons.event_note_outlined,
                  label: 'Total Reservations',
                  value: '${restaurant.totalReservationCount}',
                  caption: 'All booking types',
                  color: AppColors.primary,
                  onTap: onOpenReservations,
                ),
                MetricCard(
                  icon: Icons.directions_walk_rounded,
                  label: 'Waiting Arrival',
                  value: '${restaurant.waitingForArrivalCount}',
                  caption: 'Not arrived yet',
                  color: AppColors.warning,
                  onTap: onOpenReservations,
                ),
                MetricCard(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Arrived Customers',
                  value: '${restaurant.arrivedCount}',
                  caption: 'Ready for check-in',
                  color: AppColors.info,
                  onTap: onOpenReservations,
                ),
                MetricCard(
                  icon: Icons.restaurant_outlined,
                  label: 'Currently Dining',
                  value: '${restaurant.currentlyDiningCount}',
                  caption: 'Checked-in session',
                  color: AppColors.success,
                  onTap: onOpenReservations,
                ),
                MetricCard(
                  icon: Icons.table_bar_rounded,
                  label: 'Occupied Tables',
                  value: '${restaurant.occupiedTableCount}',
                  caption: 'Active seating',
                  color: const Color(0xFF5A5C64),
                  onTap: onOpenTables,
                ),
                MetricCard(
                  icon: Icons.cleaning_services_rounded,
                  label: 'Cleaning Tables',
                  value: '${restaurant.cleaningTableCount}',
                  caption: 'Needs cleaning',
                  color: const Color(0xFFE65100),
                  onTap: onOpenTables,
                ),
              ],
            ),
            const EmptySpace(16),
          ],
          if (session.hasTakeaway) ...[
            const SectionHeader(title: 'Takeaway'),
            const SizedBox(height: 7),
            _ResponsiveCardGrid(
              children: [
                MetricCard(
                  icon: Icons.shopping_bag_outlined,
                  label: 'Takeaway Orders',
                  value: '${takeaway.summary.totalOrdersToday}',
                  caption: 'Today',
                  color: AppColors.primary,
                  onTap: onOpenTakeaway,
                ),
                MetricCard(
                  icon: Icons.store_mall_directory_outlined,
                  label: 'Regular Takeaway',
                  value:
                      '${takeaway.orders.where((order) => order.type == TakeawayOrderType.regular).length}',
                  caption: 'Pickup orders',
                  color: AppColors.success,
                  onTap: onOpenTakeaway,
                ),
                MetricCard(
                  icon: Icons.route_outlined,
                  label: 'On-the-Way Orders',
                  value: '${takeaway.summary.onTheWayTotal}',
                  caption: 'Live journeys',
                  color: AppColors.info,
                  onTap: onOpenTakeaway,
                ),
              ],
            ),
            const EmptySpace(16),
          ],
          if (session.hasDiniTicket || diniTicket.isLive || diniTicket.orders.isNotEmpty) ...[
            const SectionHeader(title: 'DiniTicket'),
            const SizedBox(height: 7),
            _ResponsiveCardGrid(
              children: [
                MetricCard(
                  icon: Icons.receipt_long_outlined,
                  label: 'DiniTicket Orders',
                  value: '${diniTicket.orders.length}',
                  caption: 'Pre-orders',
                  color: const Color(0xFFB7791F),
                  onTap: onOpenDiniTicket,
                ),
                MetricCard(
                  icon: Icons.groups_outlined,
                  label: 'Waiting Tokens',
                  value: '${diniTicket.waitingCount}',
                  caption: 'Live queue',
                  color: AppColors.warning,
                  onTap: onOpenDiniTicket,
                ),
                MetricCard(
                  icon: Icons.confirmation_number_outlined,
                  label: 'Current Token',
                  value: diniTicket.currentToken > 0 ? 'DT-${diniTicket.currentToken}' : '—',
                  caption: 'Now serving',
                  color: AppColors.info,
                  onTap: onOpenDiniTicket,
                ),
                MetricCard(
                  icon: Icons.timelapse_rounded,
                  label: 'Average Wait Time',
                  value: '${diniTicket.settings.averagePreparationMinutes} min',
                  caption: 'Provider estimate',
                  color: AppColors.purple,
                  onTap: onOpenDiniTicket,
                ),
              ],
            ),
            const EmptySpace(16),
          ],
          const SectionHeader(title: 'Business Overview'),
          const SizedBox(height: 7),
          _ResponsiveCardGrid(
            children: [
              MetricCard(
                icon: Icons.currency_rupee_rounded,
                label: "Today's Revenue",
                value: report.dailySales.isNotEmpty && report.dailySales.last['net_sales'] != null 
                    ? '₹${report.dailySales.last['net_sales']}'
                    : '₹0',
                caption: 'View earnings',
                color: AppColors.success,
                onTap: onOpenEarnings,
              ),
              if (session.isAuthenticated && session.hasRestaurant)
                MetricCard(
                  icon: Icons.receipt_long_rounded,
                  label: 'Bill Payments',
                  value: 'View bills',
                  caption: 'Verify, approve & track',
                  color: AppColors.warning,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PayBillsScreen(
                        token: session.token!,
                        restaurantId: session.session!.restaurantId,
                      ),
                    ),
                  ),
                ),
              MetricCard(
                icon: Icons.pending_actions_outlined,
                label: 'Pending Payments',
                value: '${restaurant.pendingPayments}',
                caption: 'Review payments',
                color: AppColors.warning,
                onTap: onOpenPayments,
              ),
              ValueListenableBuilder<int>(
                valueListenable: OwnerNotificationService.instance.unreadCount,
                builder: (context, count, _) => MetricCard(
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifications',
                  value: '$count',
                  caption: 'Operational updates',
                  color: AppColors.info,
                  onTap: onOpenNotifications,
                ),
              ),
              MetricCard(
                icon: Icons.event_available_outlined,
                label: "Today's Schedule",
                value: '${restaurant.schedule.length}',
                caption: 'Upcoming events',
                color: AppColors.purple,
                onTap: onOpenReservations,
              ),
              Consumer<CorporateNegotiationProvider>(
                builder: (context, corp, _) => MetricCard(
                  icon: Icons.business_center_outlined,
                  label: 'Corporate Events',
                  value: corp.pendingRequestsCount > 0
                      ? '${corp.pendingRequestsCount} New'
                      : (corp.bookings.isNotEmpty ? '${corp.bookings.length}' : 'Manage'),
                  caption: corp.changesRequestedCount > 0
                      ? '${corp.changesRequestedCount} Revisions pending'
                      : 'Requests & Quotations',
                  color: corp.pendingRequestsCount > 0 ? const Color(0xFFFF8A00) : AppColors.primary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CorporateBookingsScreen()),
                  ),
                ),
              ),
              MetricCard(
                icon: Icons.headphones_rounded,
                label: 'Help & Support',
                value: 'Assist',
                caption: 'Raise ticket or chat',
                color: const Color(0xFFD32F2F),
                onTap: () => Navigator.pushNamed(context, '/help-support'),
              ),
            ],
          ),
          if (session.hasRestaurant && restaurant.schedule.isNotEmpty) ...[
            const EmptySpace(16),
            SectionHeader(
              title: "Today's Schedule",
              action: 'View All',
              onAction: onOpenReservations,
            ),
            const SizedBox(height: 6),
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: List.generate(restaurant.schedule.length, (index) {
                  return Column(
                    children: [
                      ListTile(
                        dense: true,
                        leading: AppIconBadge(
                          icon: index == 0
                              ? BookingType.regular.icon
                              : index == 1
                                  ? BookingType.group.icon
                                  : BookingType.corporate.icon,
                          color: index == 0
                              ? BookingType.regular.color
                              : index == 1
                                  ? BookingType.group.color
                                  : BookingType.corporate.color,
                          size: 32,
                          iconSize: 16,
                        ),
                        title: Text(
                          restaurant.schedule[index],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: AppColors.ink,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded,
                            size: 17, color: AppColors.body),
                        onTap: onOpenReservations,
                      ),
                      if (index != restaurant.schedule.length - 1)
                        const Divider(),
                    ],
                  );
                }),
              ),
            ),
          ],
          const EmptySpace(16),
          const SectionHeader(title: 'Quick Actions'),
          const SizedBox(height: 7),
          _ResponsiveCardGrid(
            compact: true,
            children: [
              if (session.hasRestaurant)
                _QuickAction(
                  icon: Icons.restaurant_menu_outlined,
                  label: 'Restaurant Menu',
                  color: AppColors.primary,
                  onTap: onOpenMenu,
                ),
              _QuickAction(
                icon: Icons.people_alt_outlined,
                label: 'Customers',
                color: AppColors.info,
                onTap: onOpenCustomers,
              ),
              _QuickAction(
                icon: Icons.payments_outlined,
                label: 'Payments',
                color: AppColors.success,
                onTap: onOpenPayments,
              ),
              _QuickAction(
                icon: Icons.request_quote_outlined,
                label: 'Invoices',
                color: AppColors.warning,
                onTap: onOpenInvoices,
              ),
              _QuickAction(
                icon: Icons.analytics_outlined,
                label: 'Analytics',
                color: AppColors.purple,
                onTap: onOpenAnalytics,
              ),
              _QuickAction(
                icon: Icons.headphones_rounded,
                label: 'Help & Support',
                color: const Color(0xFFD32F2F),
                onTap: () => Navigator.pushNamed(context, '/help-support'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.restaurantName,
    required this.notificationCount,
    required this.onOpenNotifications,
    required this.onOpenSettings,
  });

  final String? restaurantName;
  final int notificationCount;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Good Morning, 👋',
                style: TextStyle(fontSize: 10, color: AppColors.body),
              ),
              const Text(
                'Restaurant Operations',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              Text(
                restaurantName?.isNotEmpty == true
                    ? restaurantName!
                    : 'DiniBee Restaurant',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 9, color: AppColors.body),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onOpenNotifications,
          icon: Badge(
            isLabelVisible: notificationCount > 0,
            label: Text(
              notificationCount > 99 ? '99+' : '$notificationCount',
              style: const TextStyle(fontSize: 7),
            ),
            backgroundColor: AppColors.primary,
            child: const Icon(Icons.notifications_none_rounded, size: 22),
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: onOpenSettings,
          child: const RestaurantLogo(radius: 21),
        ),
      ],
    );
  }
}

class _ResponsiveCardGrid extends StatelessWidget {
  const _ResponsiveCardGrid({required this.children, this.compact = false});

  final List<Widget> children;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520
            ? 4
            : constraints.maxWidth >= 360
                ? 2
                : 2;
        final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: children
              .map(
                (child) => SizedBox(
                  width: width,
                  height: compact ? 76 : 108,
                  child: child,
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Row(
        children: [
          AppIconBadge(icon: icon, color: color, size: 31, iconSize: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
