import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../widgets/ui_components.dart';
import '../../session/state/owner_session_provider.dart';
import '../models/takeaway_models.dart';
import '../state/takeaway_provider.dart';
import 'takeaway_management_screens.dart';
import 'takeaway_widgets.dart';

enum _TakeawayFilter { all, regular, onTheWay, preparing, ready, completed }

class TakeawayOrdersScreen extends StatefulWidget {
  const TakeawayOrdersScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<TakeawayOrdersScreen> createState() => _TakeawayOrdersScreenState();
}

class _TakeawayOrdersScreenState extends State<TakeawayOrdersScreen> {
  _TakeawayFilter selected = _TakeawayFilter.all;
  bool _showSearch = false;
  String _query = '';
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _showFilterSheet() async {
    final picked = await showModalBottomSheet<_TakeawayFilter>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Filter Takeaway Orders', style: TextStyle(fontWeight: FontWeight.w800))),
            ...List.generate(_TakeawayFilter.values.length, (index) {
              const labels = ['All', 'Regular', 'On the Way', 'Preparing', 'Ready', 'Completed'];
              final value = _TakeawayFilter.values[index];
              return ListTile(
                title: Text(labels[index]),
                trailing: selected == value ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(sheetContext, value),
              );
            }),
          ],
        ),
      ),
    );
    if (!mounted || picked == null) return;
    setState(() => selected = picked);
  }

  static String _formatToday() {
    final now = DateTime.now();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    final provider = context.watch<TakeawayProvider>();
    if (!provider.started) {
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
    final filteredByStatus = switch (selected) {
      _TakeawayFilter.all => provider.orders,
      _TakeawayFilter.regular => provider.orders.where((order) => order.type == TakeawayOrderType.regular).toList(),
      _TakeawayFilter.onTheWay => provider.onTheWayOrders,
      _TakeawayFilter.preparing => provider.orders.where((order) => order.status == TakeawayWorkflowStatus.preparing).toList(),
      _TakeawayFilter.ready => provider.orders.where((order) => order.status == TakeawayWorkflowStatus.ready).toList(),
      _TakeawayFilter.completed => provider.orders.where((order) => order.status == TakeawayWorkflowStatus.completed).toList(),
    };
    final q = _query.trim().toLowerCase();
    final orders = q.isEmpty
        ? filteredByStatus
        : filteredByStatus.where((order) => '${order.orderNumber} ${order.customer} ${order.phone} ${order.status.label} ${order.type.label}'.toLowerCase().contains(q)).toList();

    return PageFrame(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(
            title: 'Takeaway Orders',
            subtitle: 'Regular pickup and live On-the-Way journeys',
            actions: [
              IconButton(
                tooltip: 'Refresh orders',
                onPressed: () {
                  if (session.isAuthenticated && session.hasRestaurant) {
                    context.read<TakeawayProvider>().updateContext(
                      session.token!,
                      session.session!.restaurantId,
                    );
                  }
                  context.read<TakeawayProvider>().refresh();
                },
                icon: const Icon(Icons.refresh_rounded, size: 21),
              ),
              IconButton(tooltip: 'Search', onPressed: () { setState(() => _showSearch = !_showSearch); if (_showSearch) { WidgetsBinding.instance.addPostFrameCallback((_) => _searchFocusNode.requestFocus()); } }, icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded, size: 21)),
              IconButton(tooltip: 'Filter', onPressed: _showFilterSheet, icon: const Icon(Icons.tune_rounded, size: 21)),
            ],
          ),
          if (_showSearch) ...[
            const EmptySpace(10),
            TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search order ID, customer, phone or status',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _query.isEmpty ? null : IconButton(onPressed: () { _searchController.clear(); setState(() => _query = ''); }, icon: const Icon(Icons.close_rounded, size: 18)),
              ),
            ),
          ],
          const EmptySpace(12),
          SurfaceCard(
            onTap: () => _openOnTheWay(context),
            backgroundColor: const Color(0xFFFFFBEB),
            borderColor: const Color(0xFFF2D37A),
            child: Row(
              children: [
                const AppIconBadge(icon: Icons.near_me_outlined, color: Color(0xFFB7791F)),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('On-the-Way Dashboard', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                      Text('Track leaving, nearby, arrived, and handover states', style: TextStyle(fontSize: 9, color: AppColors.body)),
                    ],
                  ),
                ),
                StatusPill(label: 'LIVE', color: Color(0xFFB7791F), background: Color(0xFFFFF3C4)),
                SizedBox(width: 3),
                Icon(Icons.chevron_right_rounded, color: AppColors.body),
              ],
            ),
          ),
          const EmptySpace(12),
          SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                TakeawayMetricCard(icon: Icons.shopping_bag_outlined, label: 'Total Orders', value: '${provider.summary.totalOrdersToday}', color: const Color(0xFFFF6B00), caption: 'Today'),
                const SizedBox(width: 7),
                TakeawayMetricCard(icon: Icons.near_me_outlined, label: 'On the Way', value: '${provider.summary.onTheWayTotal}', color: const Color(0xFFB7791F)),
                const SizedBox(width: 7),
                TakeawayMetricCard(icon: Icons.soup_kitchen_outlined, label: 'Preparing', value: '${provider.summary.preparing}', color: AppColors.warning),
                const SizedBox(width: 7),
                TakeawayMetricCard(icon: Icons.shopping_bag_outlined, label: 'Ready', value: '${provider.summary.ready}', color: AppColors.info),
                const SizedBox(width: 7),
                TakeawayMetricCard(icon: Icons.task_alt_rounded, label: 'Completed', value: '${provider.summary.completedToday}', color: AppColors.success, caption: 'Today'),
              ],
            ),
          ),
          const EmptySpace(12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_TakeawayFilter.values.length, (index) {
                const labels = ['All', 'Regular', 'On the Way', 'Preparing', 'Ready', 'Completed'];
                final filter = _TakeawayFilter.values[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(labels[index], style: const TextStyle(fontSize: 9.5)),
                    selected: selected == filter,
                    showCheckmark: false,
                    selectedColor: AppColors.peach,
                    side: BorderSide(color: selected == filter ? AppColors.primary : AppColors.border),
                    onSelected: (_) => setState(() => selected = filter),
                  ),
                );
              }),
            ),
          ),
          const EmptySpace(12),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.body),
                const SizedBox(width: 8),
                Text('Today, ${_formatToday()}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.ink)),
                const Spacer(),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 19, color: AppColors.body),
              ],
            ),
          ),
          const EmptySpace(12),
          if (provider.loading)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else if (orders.isEmpty)
            const SurfaceCard(child: Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No takeaway orders in this filter.'))))
          else
            ...orders.map(
              (order) {
                final action = _actionFor(order);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: TakeawayOrderCard(
                    order: order,
                    onDetails: () => _openDetails(context, order.id),
                    primaryLabel: action.label,
                    onPrimary: action.callback == null ? null : () => action.callback!(provider, order.id),
                    secondaryLabel: order.status == TakeawayWorkflowStatus.newOrder ? 'Reject' : null,
                    onSecondary: order.status == TakeawayWorkflowStatus.newOrder ? () => provider.reject(order.id) : null,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  ({String? label, void Function(TakeawayProvider, String)? callback}) _actionFor(TakeawayOrderModel order) {
    return switch (order.status) {
      TakeawayWorkflowStatus.newOrder => (label: 'Accept', callback: (TakeawayProvider provider, String id) => provider.accept(id)),
      TakeawayWorkflowStatus.confirmed => order.type == TakeawayOrderType.onTheWay
          ? (label: 'Wait for Customer', callback: (TakeawayProvider provider, String id) => provider.waitForCustomer(id))
          : (label: 'Start Preparing', callback: (TakeawayProvider provider, String id) => provider.startPreparing(id)),
      TakeawayWorkflowStatus.waitingForCustomer => order.type == TakeawayOrderType.onTheWay && order.journeyStatus == CustomerJourneyStatus.notStarted
          ? (label: 'Waiting for Customer', callback: (TakeawayProvider provider, String id) => _openDetails(context, id))
          : (label: 'Start Preparing', callback: (TakeawayProvider provider, String id) => provider.startPreparing(id)),
      TakeawayWorkflowStatus.preparing => (label: 'Mark Ready', callback: (TakeawayProvider provider, String id) => provider.markReady(id)),
      TakeawayWorkflowStatus.ready => (label: 'Verify Pickup', callback: (TakeawayProvider provider, String id) => _openVerification(context, id)),
      TakeawayWorkflowStatus.pickedUp => (label: 'Complete', callback: (TakeawayProvider provider, String id) => provider.complete(id)),
      _ => (label: null, callback: null),
    };
  }

  void _openDetails(BuildContext context, String id) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TakeawayOrderDetailsScreen(orderId: id, onRootSelected: widget.onRootSelected),
    ));
  }

  Future<void> _openVerification(BuildContext context, String id) async {
    final message = await Navigator.of(context).push<String>(MaterialPageRoute<String>(
      builder: (_) => TakeawayVerificationScreen(orderId: id, onRootSelected: widget.onRootSelected),
    ));
    if (!mounted || message == null) return;

    // Reload from backend after successful handover so the order immediately
    // appears under COMPLETED and the Ready/Verify Pickup action disappears.
    await context.read<TakeawayProvider>().refresh();
    if (!mounted) return;
    showAppMessage(context, message);
  }

  void _openOnTheWay(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => OnTheWayDashboardScreen(onRootSelected: widget.onRootSelected),
    ));
  }
}
