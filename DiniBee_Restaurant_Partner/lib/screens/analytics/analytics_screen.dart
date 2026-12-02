import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/network/api_config.dart';
import '../../features/diniticket/state/diniticket_provider.dart';
import '../../features/reports/state/report_provider.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/takeaway/state/takeaway_provider.dart';
import '../../models/app_models.dart';
import '../../widgets/charts.dart';
import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    final restaurant = context.watch<RestaurantOperationsProvider>();
    final takeaway = context.watch<TakeawayProvider>();
    final diniTicket = context.watch<DiniTicketProvider>();
    final report = context.watch<ReportProvider>();

    if (!restaurant.started) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          if (session.isAuthenticated && session.hasRestaurant) {
            context.read<RestaurantOperationsProvider>().updateContext(
              session.token!,
              session.session!.restaurantId,
            );
          }
          context.read<RestaurantOperationsProvider>().ensureLoaded();
        }
      });
    }

    if (session.hasTakeaway && !takeaway.started) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          if (session.isAuthenticated && session.hasRestaurant) {
            context.read<TakeawayProvider>().updateContext(
              session.token!,
              session.session!.restaurantId,
            );
          }
          context.read<TakeawayProvider>().ensureLoaded();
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
    
    if (session.isAuthenticated && session.hasRestaurant) {
      report.updateContext(session.token!, session.session!.restaurantId);
      if (!report.isLoading && report.dailySales.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            context.read<ReportProvider>().loadReports();
          }
        });
      }
    }

    int reservationRevenue(BookingType type) => restaurant.reservations
        .where((reservation) => reservation.type == type)
        .fold<int>(0, (sum, reservation) => sum + reservation.paymentAmount);

    final regularRevenue = reservationRevenue(BookingType.regular);
    final groupRevenue = reservationRevenue(BookingType.group);
    final corporateRevenue = reservationRevenue(BookingType.corporate);
    final takeawayRevenue = takeaway.orders
        .fold<int>(0, (sum, order) => sum + order.total);
    final diniTicketRevenue = diniTicket.orders
        .fold<int>(0, (sum, order) => sum + order.amount);
    final revenue = (session.hasRestaurant ? restaurant.todayRevenue : 0) +
        (session.hasTakeaway ? takeawayRevenue : 0) +
        ((session.hasDiniTicket || diniTicket.isLive || diniTicket.orders.isNotEmpty) ? diniTicketRevenue : 0);
    final metrics = <_AnalyticsMetric>[
      _AnalyticsMetric('Total Revenue', '₹$revenue', Icons.bar_chart_rounded,
          AppColors.success),
      if (session.hasRestaurant) ...[
        _AnalyticsMetric('Reservation Revenue', '₹$regularRevenue',
            Icons.event_available_outlined, AppColors.info),
        _AnalyticsMetric('Group Revenue', '₹$groupRevenue',
            Icons.groups_2_outlined, AppColors.warning),
        _AnalyticsMetric('Corporate Revenue', '₹$corporateRevenue',
            Icons.business_outlined, AppColors.purple),
      ],
      if (session.hasTakeaway)
        _AnalyticsMetric('Takeaway Revenue', '₹$takeawayRevenue',
            Icons.shopping_bag_outlined, AppColors.primary),
      if (session.hasDiniTicket || diniTicket.isLive || diniTicket.orders.isNotEmpty)
        _AnalyticsMetric('DiniTicket Revenue', '₹$diniTicketRevenue',
            Icons.confirmation_number_outlined, Color(0xFFB7791F)),
    ];

    return DetailPageScaffold(
      currentIndex: 0,
      onRootSelected: onRootSelected,
      body: PageFrame(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeader(
              title: 'Analytics',
              subtitle: 'Performance across enabled business services',
              showBack: true,
              actions: [
                OutlinedButton.icon(
                  onPressed: () => showAppMessage(context, 'Date range opened.'),
                  icon: const Icon(Icons.calendar_today_outlined, size: 14),
                  label: const Text('This Week', style: TextStyle(fontSize: 9)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.border),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            const EmptySpace(14),
            _MetricGrid(metrics: metrics),
            const EmptySpace(11),
            SurfaceCard(
              child: Column(
                children: [
                  SectionHeader(
                    title: 'Revenue Overview',
                    action: 'View Details',
                    onAction: () =>
                        showAppMessage(context, 'Revenue report opened.'),
                  ),
                  const SizedBox(height: 5),
                  if (report.isLoading)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (report.dailySales.isNotEmpty)
                    LineChart(
                      values: report.dailySales.map((e) => (e['net_sales'] as num?)?.toDouble() ?? 0).toList(),
                      labels: report.dailySales.map((e) => e['period'].toString().substring(5, 10)).toList(),
                      color: AppColors.success,
                      height: 165,
                      highlightIndex: report.dailySales.length - 1,
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('No revenue data found for this week.'),
                    ),
                ],
              ),
            ),
            const EmptySpace(11),
            LayoutBuilder(
              builder: (context, constraints) {
                final panels = <Widget>[
                  _OrdersBreakdown(
                    regular: restaurant.regularReservationCount,
                    group: restaurant.groupReservationCount,
                    corporate: restaurant.corporateReservationCount,
                    takeaway: session.hasTakeaway
                        ? takeaway.summary.totalOrdersToday
                        : 0,
                    diniTicket:
                        session.hasDiniTicket ? diniTicket.orders.length : 0,
                  ),
                  _TopItemsPanel(report.menuPerformance, menuItems: restaurant.menuItems),
                ];
                if (constraints.maxWidth < 520) {
                  return Column(
                    children: [
                      panels[0],
                      const SizedBox(height: 10),
                      panels[1],
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: panels[0]),
                    const SizedBox(width: 10),
                    Expanded(child: panels[1]),
                  ],
                );
              },
            ),
            const EmptySpace(11),
            _OperationalMetrics(
              tableOccupancy: report.tableOccupancy,
              averageSpend: '₹812',
              corporateCustomers: '${restaurant.corporateReservationCount}',
              outstandingInvoices: '2',
            ),
            const EmptySpace(11),
            SurfaceCard(
              backgroundColor: AppColors.peachSoft,
              borderColor: AppColors.peach,
              onTap: () => showAppMessage(context, 'Performance insight opened.'),
              child: const Row(
                children: [
                  AppIconBadge(
                    icon: Icons.lightbulb_outline_rounded,
                    color: AppColors.primary,
                    size: 36,
                    iconSize: 18,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Corporate events lead revenue while regular bookings provide the highest visit frequency.',
                      style: TextStyle(fontSize: 9.5, color: AppColors.body),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      size: 18, color: AppColors.body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.metrics});

  final List<_AnalyticsMetric> metrics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 3 : 2;
        final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: metrics
              .map(
                (metric) => SizedBox(
                  width: width,
                  height: 96,
                  child: MetricCard(
                    icon: metric.icon,
                    label: metric.label,
                    value: metric.value,
                    color: metric.color,
                  ),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _OrdersBreakdown extends StatelessWidget {
  const _OrdersBreakdown({
    required this.regular,
    required this.group,
    required this.corporate,
    required this.takeaway,
    required this.diniTicket,
  });

  final int regular;
  final int group;
  final int corporate;
  final int takeaway;
  final int diniTicket;

  @override
  Widget build(BuildContext context) {
    final total = regular + group + corporate + takeaway + diniTicket;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Booking & Order Count',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink)),
          const SizedBox(height: 12),
          Row(
            children: [
              DonutChart(
                values: [
                  regular.toDouble(),
                  group.toDouble(),
                  corporate.toDouble(),
                  takeaway.toDouble(),
                  diniTicket.toDouble(),
                ],
                colors: const [
                  AppColors.info,
                  AppColors.warning,
                  AppColors.purple,
                  AppColors.primary,
                  Color(0xFFB7791F),
                ],
                size: 96,
                centerText: '$total\nTotal',
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    _LegendRow('Regular', '$regular', AppColors.info),
                    _LegendRow('Group', '$group', AppColors.warning),
                    _LegendRow('Corporate', '$corporate', AppColors.purple),
                    _LegendRow('Takeaway', '$takeaway', AppColors.primary),
                    _LegendRow('DiniTicket', '$diniTicket', const Color(0xFFB7791F)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TopItemsPanel extends StatelessWidget {
  const _TopItemsPanel(this.menuPerformance, {this.menuItems = const []});
  
  final List<Map<String, dynamic>> menuPerformance;
  final List<MenuItemModel> menuItems;

  @override
  Widget build(BuildContext context) {
    if (menuPerformance.isEmpty) {
      return const SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Popular Menu Items',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink)),
            SizedBox(height: 9),
            Text('No performance data found.'),
          ],
        ),
      );
    }
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Popular Menu Items',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink)),
          const SizedBox(height: 9),
          ...menuPerformance.take(4).toList().asMap().entries.map((entry) {
            final itemName = entry.value['item_name']?.toString() ?? entry.value['itemName']?.toString() ?? 'Item';
            final rawCount = entry.value['order_count'] ?? entry.value['quantity'] ?? entry.value['count'];
            final countStr = rawCount != null ? '$rawCount orders' : 'Popular';

            String? imgUrl = entry.value['image_url']?.toString() ?? entry.value['imageUrl']?.toString();
            if ((imgUrl == null || imgUrl.trim().isEmpty) && menuItems.isNotEmpty) {
              final match = menuItems.where((m) =>
                (entry.value['menu_item_id'] != null && m.id == entry.value['menu_item_id']?.toString()) ||
                m.name.trim().toLowerCase() == itemName.trim().toLowerCase()
              ).firstOrNull;
              if (match != null && match.imageUrl != null && match.imageUrl!.trim().isNotEmpty) {
                imgUrl = match.imageUrl!.trim();
              }
            }

            return _TopItem(
              '${entry.key + 1}',
              imgUrl,
              itemName,
              countStr,
            );
          }),
        ],
      ),
    );
  }
}

class _OperationalMetrics extends StatelessWidget {
  const _OperationalMetrics({
    required this.tableOccupancy,
    required this.averageSpend,
    required this.corporateCustomers,
    required this.outstandingInvoices,
  });

  final List<Map<String, dynamic>> tableOccupancy;
  final String averageSpend;
  final String corporateCustomers;
  final String outstandingInvoices;

  @override
  Widget build(BuildContext context) {
    final occStr = tableOccupancy.isNotEmpty 
      ? '${tableOccupancy.first['occupied_tables']}/${tableOccupancy.first['total_tables']}'
      : '0/0';
    final items = <_AnalyticsMetric>[
      _AnalyticsMetric('Table Utilization', occStr,
          Icons.table_restaurant_outlined, AppColors.info),
      _AnalyticsMetric('Average Spend', averageSpend,
          Icons.currency_rupee_rounded, AppColors.success),
      _AnalyticsMetric('Corporate Customers', corporateCustomers,
          Icons.business_outlined, AppColors.purple),
      _AnalyticsMetric('Outstanding Invoices', outstandingInvoices,
          Icons.request_quote_outlined, AppColors.warning),
    ];
    return _MetricGrid(metrics: items);
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Expanded(
              child: Text(label,
                  style: const TextStyle(fontSize: 8, color: AppColors.body))),
          Text(value,
              style: const TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink)),
        ],
      ),
    );
  }
}

class _TopItem extends StatelessWidget {
  const _TopItem(this.rank, this.imageUrl, this.name, this.sales);
  final String rank;
  final String? imageUrl;
  final String name;
  final String sales;

  String? _resolveUrl(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    if (value.startsWith('http://') || value.startsWith('https://')) return value;
    if (value.startsWith('assets/')) return value;
    try {
      final api = Uri.parse(ApiConfig.baseUrl);
      final base = api.replace(path: '/', query: null, fragment: null);
      return base.resolve(value.startsWith('/') ? value.substring(1) : value).toString();
    } catch (_) {
      return value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = _resolveUrl(imageUrl);
    Widget imageWidget;
    if (url != null && url.isNotEmpty) {
      if (url.startsWith('http://') || url.startsWith('https://')) {
        imageWidget = Image.network(
          url,
          width: 32,
          height: 32,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/images/restaurant.png',
            width: 32,
            height: 32,
            fit: BoxFit.cover,
          ),
        );
      } else if (url.startsWith('assets/')) {
        imageWidget = Image.asset(
          url,
          width: 32,
          height: 32,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/images/restaurant.png',
            width: 32,
            height: 32,
            fit: BoxFit.cover,
          ),
        );
      } else {
        imageWidget = Image.asset(
          'assets/images/restaurant.png',
          width: 32,
          height: 32,
          fit: BoxFit.cover,
        );
      }
    } else {
      imageWidget = Image.asset(
        'assets/images/restaurant.png',
        width: 32,
        height: 32,
        fit: BoxFit.cover,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(rank,
              style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary)),
          const SizedBox(width: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: SizedBox(
              width: 32,
              height: 32,
              child: imageWidget,
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink)),
          ),
          Text(sales,
              style: const TextStyle(fontSize: 8, color: AppColors.success)),
        ],
      ),
    );
  }
}

class _AnalyticsMetric {
  const _AnalyticsMetric(this.label, this.value, this.icon, this.color);
  final String label;
  final String value;
  final IconData icon;
  final Color color;
}
