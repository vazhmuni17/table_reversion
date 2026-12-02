import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../models/app_models.dart';
import '../../widgets/ui_components.dart';
import 'order_details_screen.dart';

class FoodOrdersScreen extends StatefulWidget {
  const FoodOrdersScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<FoodOrdersScreen> createState() => _FoodOrdersScreenState();
}

class _FoodOrdersScreenState extends State<FoodOrdersScreen> {
  BookingType? _selectedType;
  OrderStatus? _selectedStatus;
  String _query = '';
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _showQuickFilters(BuildContext context) async {
    final picked = await showModalBottomSheet<OrderStatus?>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Filter Food Orders', style: TextStyle(fontWeight: FontWeight.w800))),
            ListTile(title: const Text('All statuses'), trailing: _selectedStatus == null ? const Icon(Icons.check_rounded) : null, onTap: () => Navigator.pop(sheetContext, null)),
            ...OrderStatus.values.map((status) => ListTile(
              title: Text(status.label),
              trailing: _selectedStatus == status ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(sheetContext, status),
            )),
          ],
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _selectedStatus = picked);
  }

  String _todayLabel() {
    final now = DateTime.now();
    const months = <String>['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return 'Today, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  List<FoodOrder> _visible(RestaurantOperationsProvider provider) {
    final query = _query.trim().toLowerCase();
    return provider.foodOrders.where((order) {
      final typeMatches =
          _selectedType == null || order.bookingType == _selectedType;
      final statusMatches =
          _selectedStatus == null || order.status == _selectedStatus;
      final queryMatches = query.isEmpty ||
          '${order.id} ${order.bookingId} ${order.customer} ${order.table}'
              .toLowerCase()
              .contains(query);
      return typeMatches && statusMatches && queryMatches;
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RestaurantOperationsProvider>();
    if (!provider.started) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.read<RestaurantOperationsProvider>().ensureLoaded();
        }
      });
    }
    final orders = _visible(provider);

    return PageFrame(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(
            title: 'Food Orders',
            subtitle: 'Regular, group and corporate dine-in orders',
            actions: [
              IconButton(tooltip: 'Refresh', onPressed: () => context.read<RestaurantOperationsProvider>().load(), icon: const Icon(Icons.refresh_rounded, size: 21)),
              IconButton(tooltip: 'Search', onPressed: () => _searchFocusNode.requestFocus(), icon: const Icon(Icons.search_rounded, size: 21)),
              IconButton(tooltip: 'Filter', onPressed: () => _showQuickFilters(context), icon: const Icon(Icons.tune_rounded, size: 21)),
            ],
          ),
          const EmptySpace(13),
          TextField(
            focusNode: _searchFocusNode,
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Search order, booking, customer or table',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
            ),
          ),
          const EmptySpace(10),
          _TypeFilters(
            selected: _selectedType,
            provider: provider,
            onSelected: (type) => setState(() => _selectedType = type),
          ),
          const EmptySpace(10),
          _OrderMetrics(provider: provider),
          const EmptySpace(10),
          _StatusFilters(
            selected: _selectedStatus,
            onSelected: (status) => setState(() => _selectedStatus = status),
          ),
          const EmptySpace(10),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 14, color: AppColors.body),
              const SizedBox(width: 7),
              Text(_todayLabel(),
                  style: const TextStyle(fontSize: 10, color: AppColors.ink)),
              const Spacer(),
              Text('${orders.length} orders',
                  style: const TextStyle(fontSize: 9, color: AppColors.body)),
            ],
          ),
          const EmptySpace(8),
          if (provider.loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (orders.isEmpty)
            const SurfaceCard(
              child: Center(child: Text('No orders match these filters.')),
            )
          else
            ...orders.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _OrderCard(
                  order: order,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OrderDetailsScreen(
                        orderId: order.id,
                        onRootSelected: widget.onRootSelected,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TypeFilters extends StatelessWidget {
  const _TypeFilters({
    required this.selected,
    required this.provider,
    required this.onSelected,
  });

  final BookingType? selected;
  final RestaurantOperationsProvider provider;
  final ValueChanged<BookingType?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final type = index == 0 ? null : BookingType.values[index - 1];
          final count = type == null
              ? provider.foodOrders.length
              : provider.orderTypeCount(type);
          final active = selected == type;
          return ChoiceChip(
            selected: active,
            showCheckmark: false,
            selectedColor: AppColors.peach,
            side: BorderSide(
                color: active ? AppColors.primary : AppColors.border),
            label: Text(
              '${type?.label ?? 'All'} ($count)',
              style: const TextStyle(fontSize: 9.5),
            ),
            onSelected: (_) => onSelected(type),
          );
        },
      ),
    );
  }
}

class _StatusFilters extends StatelessWidget {
  const _StatusFilters({required this.selected, required this.onSelected});

  final OrderStatus? selected;
  final ValueChanged<OrderStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    final statuses = <OrderStatus?>[
      null,
      OrderStatus.newOrder,
      OrderStatus.accepted,
      OrderStatus.preparing,
      OrderStatus.ready,
      OrderStatus.served,
      OrderStatus.completed,
    ];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: statuses.length,
        separatorBuilder: (_, __) => const SizedBox(width: 5),
        itemBuilder: (context, index) {
          final status = statuses[index];
          final active = selected == status;
          return FilterChip(
            selected: active,
            showCheckmark: false,
            label: Text(status?.label ?? 'All Statuses',
                style: const TextStyle(fontSize: 8.5)),
            selectedColor: AppColors.peachSoft,
            side: BorderSide(
                color: active ? AppColors.primary : AppColors.border),
            onSelected: (_) => onSelected(status),
          );
        },
      ),
    );
  }
}

class _OrderMetrics extends StatelessWidget {
  const _OrderMetrics({required this.provider});

  final RestaurantOperationsProvider provider;

  @override
  Widget build(BuildContext context) {
    final metrics = <({String label, int value, IconData icon, Color color})>[
      (label: 'Total', value: provider.foodOrders.length, icon: Icons.receipt_long_outlined, color: AppColors.primary),
      (label: 'New', value: provider.orderStatusCount(OrderStatus.newOrder), icon: Icons.fiber_new_rounded, color: AppColors.info),
      (label: 'Preparing', value: provider.orderStatusCount(OrderStatus.preparing), icon: Icons.soup_kitchen_outlined, color: AppColors.warning),
      (label: 'Ready', value: provider.orderStatusCount(OrderStatus.ready), icon: Icons.task_alt_rounded, color: AppColors.success),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 330 ? 2 : 4;
        final width = (constraints.maxWidth - (columns - 1) * 7) / columns;
        return Wrap(
          spacing: 7,
          runSpacing: 7,
          children: metrics
              .map(
                (metric) => SizedBox(
                  width: width,
                  height: 88,
                  child: MetricCard(
                    icon: metric.icon,
                    label: metric.label,
                    value: '${metric.value}',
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

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final FoodOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(11),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusPill(
                label: order.bookingType.label,
                color: order.bookingType.color,
                background: order.bookingType.color.withValues(alpha: .10),
                icon: order.bookingType.icon,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text('${order.id} · ${order.bookingId}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
              ),
              StatusPill(
                label: order.status.label,
                color: order.status.color,
                background: order.status.background,
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              const Icon(Icons.person_outline_rounded,
                  size: 13, color: AppColors.body),
              const SizedBox(width: 4),
              Expanded(
                child: Text(order.customer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 9.5, color: AppColors.ink)),
              ),
              Text('₹${order.total}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
            ],
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 8,
            runSpacing: 5,
            children: [
              _OrderFact(icon: Icons.schedule_outlined, value: order.time),
              _OrderFact(icon: Icons.table_restaurant_outlined, value: order.table),
              _OrderFact(icon: Icons.groups_2_outlined, value: '${order.guests} Guests'),
              _OrderFact(icon: Icons.restaurant_menu_outlined, value: '${order.itemCount} Items'),
              _OrderFact(
                icon: Icons.payments_outlined,
                value: order.paymentStatus.label,
                color: order.paymentStatus.color,
              ),
            ],
          ),
          if (order.specialInstructions.isNotEmpty) ...[
            const Divider(height: 16),
            Text('Note: ${order.specialInstructions}',
                style: const TextStyle(fontSize: 8.5, color: AppColors.body)),
          ],
        ],
      ),
    );
  }
}

class _OrderFact extends StatelessWidget {
  const _OrderFact({
    required this.icon,
    required this.value,
    this.color = AppColors.body,
  });

  final IconData icon;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(value, style: TextStyle(fontSize: 8.5, color: color)),
      ],
    );
  }
}
