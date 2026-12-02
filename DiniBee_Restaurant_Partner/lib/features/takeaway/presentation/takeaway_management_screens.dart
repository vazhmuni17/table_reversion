import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../widgets/owner_navigation.dart';
import '../../../widgets/ui_components.dart';
import '../models/takeaway_models.dart';
import '../state/takeaway_provider.dart';
import 'takeaway_widgets.dart';

class OnTheWayDashboardScreen extends StatelessWidget {
  const OnTheWayDashboardScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TakeawayProvider>();
    final orders = provider.onTheWayOrders;
    return DetailPageScaffold(
      currentIndex: 3,
      onRootSelected: onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeader(
              title: 'On-the-Way Takeaway',
              subtitle: 'Prepare takeaway orders based on customer journey and arrival time.',
              showBack: true,
              actions: [
                IconButton(
                  tooltip: 'History',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TakeawayHistoryScreen(onRootSelected: onRootSelected),
                    ),
                  ),
                  icon: const Icon(Icons.history_rounded, size: 21),
                ),
              ],
            ),
            const EmptySpace(12),
            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  TakeawayMetricCard(icon: Icons.fiber_new_outlined, label: 'New Orders', value: '${provider.summary.newOrders}', color: const Color(0xFFFF6B00)),
                  const SizedBox(width: 7),
                  TakeawayMetricCard(icon: Icons.directions_run_rounded, label: 'Leaving Now', value: '${provider.summary.leavingNow}', color: AppColors.warning),
                  const SizedBox(width: 7),
                  TakeawayMetricCard(icon: Icons.soup_kitchen_outlined, label: 'Preparing', value: '${provider.summary.preparing}', color: const Color(0xFFD97706)),
                  const SizedBox(width: 7),
                  TakeawayMetricCard(icon: Icons.near_me_outlined, label: 'Nearby', value: '${provider.summary.nearby}', color: AppColors.purple),
                  const SizedBox(width: 7),
                  TakeawayMetricCard(icon: Icons.location_on_outlined, label: 'Arrived', value: '${provider.summary.arrived}', color: AppColors.success),
                  const SizedBox(width: 7),
                  TakeawayMetricCard(icon: Icons.shopping_bag_outlined, label: 'Ready', value: '${provider.summary.ready}', color: AppColors.info),
                  const SizedBox(width: 7),
                  TakeawayMetricCard(icon: Icons.task_alt_rounded, label: 'Completed Today', value: '${provider.summary.completedToday}', color: AppColors.success, caption: 'Today'),
                ],
              ),
            ),
            const EmptySpace(12),
            SurfaceCard(
              backgroundColor: AppColors.infoSoft,
              borderColor: const Color(0xFFBED0FF),
              child: Row(
                children: [
                  const AppIconBadge(icon: Icons.notifications_active_outlined, color: AppColors.info),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Journey alerts are active', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        Text('Start preparation when customers leave or approach.', style: TextStyle(fontSize: 9, color: AppColors.body)),
                      ],
                    ),
                  ),
                  Text('${orders.where((order) => !order.status.isFinished).length} active', style: const TextStyle(fontSize: 9, color: AppColors.info, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const EmptySpace(14),
            const SectionHeader(title: 'Active Journeys'),
            const SizedBox(height: 7),
            if (orders.where((order) => !order.status.isFinished).isEmpty)
              const SurfaceCard(child: Center(child: Text('No active On-the-Way orders.')))
            else
              ...orders.where((order) => !order.status.isFinished).map(
                (order) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: TakeawayOrderCard(
                    order: order,
                    onDetails: () => _openDetails(context, order.id),
                    primaryLabel: _label(order),
                    onPrimary: () => _perform(context, provider, order),
                    secondaryLabel: order.status == TakeawayWorkflowStatus.newOrder ? 'Reject' : null,
                    onSecondary: order.status == TakeawayWorkflowStatus.newOrder ? () => provider.reject(order.id) : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _label(TakeawayOrderModel order) => switch (order.status) {
        TakeawayWorkflowStatus.newOrder => 'Accept',
        TakeawayWorkflowStatus.confirmed => 'Wait for Customer',
        TakeawayWorkflowStatus.waitingForCustomer => order.journeyStatus == CustomerJourneyStatus.notStarted ? 'Waiting for Customer' : 'Start Preparing',
        TakeawayWorkflowStatus.preparing => 'Mark Ready',
        TakeawayWorkflowStatus.ready => 'Verify Pickup',
        TakeawayWorkflowStatus.pickedUp => 'Complete',
        _ => 'View Details',
      };

  void _perform(BuildContext context, TakeawayProvider provider, TakeawayOrderModel order) {
    switch (order.status) {
      case TakeawayWorkflowStatus.newOrder:
        provider.accept(order.id);
        return;
      case TakeawayWorkflowStatus.confirmed:
        provider.waitForCustomer(order.id);
        return;
      case TakeawayWorkflowStatus.waitingForCustomer:
        if (order.journeyStatus == CustomerJourneyStatus.notStarted) {
          _openDetails(context, order.id);
        } else {
          provider.startPreparing(order.id);
        }
        return;
      case TakeawayWorkflowStatus.preparing:
        provider.markReady(order.id);
        return;
      case TakeawayWorkflowStatus.ready:
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => TakeawayVerificationScreen(orderId: order.id, onRootSelected: onRootSelected),
        ));
        return;
      case TakeawayWorkflowStatus.pickedUp:
        provider.complete(order.id);
        return;
      case TakeawayWorkflowStatus.completed:
      case TakeawayWorkflowStatus.rejected:
      case TakeawayWorkflowStatus.cancelled:
        _openDetails(context, order.id);
        return;
    }
  }

  void _openDetails(BuildContext context, String id) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TakeawayOrderDetailsScreen(orderId: id, onRootSelected: onRootSelected),
    ));
  }
}

class TakeawayOrderDetailsScreen extends StatelessWidget {
  const TakeawayOrderDetailsScreen({required this.orderId, required this.onRootSelected, super.key});

  final String orderId;
  final ValueChanged<int> onRootSelected;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TakeawayProvider>();
    final order = provider.findOrder(orderId);
    if (order == null) {
      return DetailPageScaffold(
        currentIndex: 3,
        onRootSelected: onRootSelected,
        body: const Center(child: Text('Takeaway order not found.')),
      );
    }
    final statusColor = takeawayStatusColor(order.status);
    return DetailPageScaffold(
      currentIndex: 3,
      onRootSelected: onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeader(
              title: 'Order Details',
              subtitle: order.orderNumber.isEmpty ? order.id : order.orderNumber,
              showBack: true,
              actions: [
                IconButton(onPressed: () => showAppMessage(context, 'Calling ${order.customer}…'), icon: const Icon(Icons.call_outlined, size: 20)),
              ],
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                StatusPill(label: order.status.label, color: statusColor, background: statusColor.withValues(alpha: .10)),
                StatusPill(label: order.type.label, color: const Color(0xFFB7791F), background: const Color(0xFFFFF3C4), icon: Icons.near_me_outlined),
                StatusPill(label: order.paymentStatus.label, color: AppColors.success, background: AppColors.successSoft, icon: Icons.payments_outlined),
              ],
            ),
            const EmptySpace(12),
            SurfaceCard(
              child: Row(
                children: [
                  const CircleAvatar(backgroundColor: AppColors.peach, child: Icon(Icons.person_outline_rounded, color: AppColors.primary)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.customer, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        Text(order.phone, style: const TextStyle(fontSize: 10, color: AppColors.body)),
                        Text('Placed at ${order.orderTime}', style: const TextStyle(fontSize: 9, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (order.type == TakeawayOrderType.onTheWay) ...[
              const EmptySpace(10),
              SurfaceCard(
                backgroundColor: const Color(0xFFFFFBEB),
                borderColor: const Color(0xFFF2D37A),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppIconBadge(icon: Icons.near_me_outlined, color: journeyColor(order.journeyStatus), size: 34, iconSize: 18),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(order.journeyStatus.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                              Text('${order.distanceLabel} away  •  ETA ${order.etaMinutes} min', style: const TextStyle(fontSize: 10, color: AppColors.body)),
                            ],
                          ),
                        ),
                        PopupMenuButton<CustomerJourneyStatus>(
                          tooltip: 'Update customer journey',
                          onSelected: (value) => provider.updateJourney(order.id, value),
                          itemBuilder: (_) => CustomerJourneyStatus.values
                              .map((status) => PopupMenuItem(value: status, child: Text(status.label)))
                              .toList(),
                          icon: const Icon(Icons.edit_location_alt_outlined, color: Color(0xFFB7791F)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 15, color: AppColors.body),
                        const SizedBox(width: 5),
                        Expanded(child: Text(order.destination, style: const TextStyle(fontSize: 9.5, color: AppColors.body))),
                      ],
                    ),
                    if (order.status == TakeawayWorkflowStatus.confirmed &&
                        order.journeyStatus == CustomerJourneyStatus.notStarted) ...[
                      const SizedBox(height: 8),
                      const Text('Waiting for customer to start the journey.', style: TextStyle(fontSize: 9.5, color: AppColors.body, fontWeight: FontWeight.w600)),
                    ],
                    if (order.journeyStatus == CustomerJourneyStatus.leavingNow) ...[
                      const SizedBox(height: 8),
                      const Text('Customer has started the journey. Recommended action: Start preparing now.', style: TextStyle(fontSize: 9.5, color: AppColors.warning, fontWeight: FontWeight.w700)),
                    ],
                    if (order.journeyStatus == CustomerJourneyStatus.nearby) ...[
                      const SizedBox(height: 8),
                      const Text('Customer is nearby. Prioritize this order for arrival.', style: TextStyle(fontSize: 9.5, color: AppColors.purple, fontWeight: FontWeight.w700)),
                    ],
                    if (order.journeyStatus == CustomerJourneyStatus.arrived) ...[
                      const SizedBox(height: 8),
                      const StatusPill(
                        label: 'Customer tapped “I Have Reached”',
                        color: AppColors.success,
                        background: AppColors.successSoft,
                        icon: Icons.notifications_active_outlined,
                      ),
                    ],
                    if (order.status == TakeawayWorkflowStatus.preparing) ...[
                      const SizedBox(height: 8),
                      Text(
                        order.etaMinutes > 0
                            ? 'Order is being prepared  •  Estimated ready in ${order.etaMinutes} min'
                            : 'Order is being prepared by kitchen',
                        style: const TextStyle(fontSize: 9, color: AppColors.body),
                      ),
                    ],
                  ],
                ),
              ),
              const EmptySpace(10),
              _JourneyTimeline(order: order),
            ],
            const EmptySpace(10),
            _OrderTimeline(order: order),
            const EmptySpace(10),
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 11, 12, 7),
                    child: Align(alignment: Alignment.centerLeft, child: Text('Order Items', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink))),
                  ),
                  ...order.items.map(
                    (item) => Column(
                      children: [
                        const Divider(),
                        ListTile(
                          dense: true,
                          leading: ClipRRect(borderRadius: BorderRadius.circular(7), child: _buildTakeawayItemImage(item.asset)),
                          title: Text(item.name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                          subtitle: Text('${item.quantity} × ₹${item.price}', style: const TextStyle(fontSize: 9)),
                          trailing: Text('₹${item.total}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Expanded(child: Text('Total', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                        Text('₹${order.total}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const EmptySpace(12),
            if (!order.status.isFinished) ...[
              _MainOrderAction(order: order, provider: provider, onRootSelected: onRootSelected),
              const SizedBox(height: 7),
              OutlinedButton(
                onPressed: () => provider.cancel(order.id),
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, minimumSize: const Size(double.infinity, 42)),
                child: const Text('Cancel Order'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MainOrderAction extends StatelessWidget {
  const _MainOrderAction({required this.order, required this.provider, required this.onRootSelected});

  final TakeawayOrderModel order;
  final TakeawayProvider provider;
  final ValueChanged<int> onRootSelected;

  @override
  Widget build(BuildContext context) {
    final label = switch (order.status) {
      TakeawayWorkflowStatus.newOrder => 'Accept Order',
      TakeawayWorkflowStatus.confirmed => order.type == TakeawayOrderType.onTheWay ? 'Wait for Customer' : 'Start Preparing',
      TakeawayWorkflowStatus.waitingForCustomer => order.type == TakeawayOrderType.onTheWay && order.journeyStatus == CustomerJourneyStatus.notStarted ? 'Waiting for Customer' : 'Start Preparing',
      TakeawayWorkflowStatus.preparing => 'Mark as Ready',
      TakeawayWorkflowStatus.ready => 'Verify & Handover',
      TakeawayWorkflowStatus.pickedUp => 'Complete Order',
      _ => 'View Order',
    };
    final icon = switch (order.status) {
      TakeawayWorkflowStatus.newOrder => Icons.check_rounded,
      TakeawayWorkflowStatus.confirmed => order.type == TakeawayOrderType.onTheWay ? Icons.hourglass_top_rounded : Icons.soup_kitchen_outlined,
      TakeawayWorkflowStatus.waitingForCustomer || TakeawayWorkflowStatus.preparing => Icons.soup_kitchen_outlined,
      TakeawayWorkflowStatus.ready => Icons.verified_user_outlined,
      TakeawayWorkflowStatus.pickedUp => Icons.task_alt_rounded,
      _ => Icons.receipt_long_outlined,
    };
    final VoidCallback callback = switch (order.status) {
      TakeawayWorkflowStatus.newOrder => () => provider.accept(order.id),
      TakeawayWorkflowStatus.confirmed => order.type == TakeawayOrderType.onTheWay
          ? () => provider.waitForCustomer(order.id)
          : () => provider.startPreparing(order.id),
      TakeawayWorkflowStatus.waitingForCustomer => order.type == TakeawayOrderType.onTheWay && order.journeyStatus == CustomerJourneyStatus.notStarted
          ? () => showAppMessage(context, 'Waiting for the customer to tap Leaving Now.')
          : () => provider.startPreparing(order.id),
      TakeawayWorkflowStatus.preparing => () => provider.markReady(order.id),
      TakeawayWorkflowStatus.ready => () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TakeawayVerificationScreen(orderId: order.id, onRootSelected: onRootSelected),
          ),
        ),
      TakeawayWorkflowStatus.pickedUp => () => provider.complete(order.id),
      _ => () {},
    };
    return PrimaryButton(label: label, icon: icon, onPressed: callback);
  }
}

class TakeawayVerificationScreen extends StatefulWidget {
  const TakeawayVerificationScreen({required this.orderId, required this.onRootSelected, super.key});

  final String orderId;
  final ValueChanged<int> onRootSelected;

  @override
  State<TakeawayVerificationScreen> createState() => _TakeawayVerificationScreenState();
}

class _TakeawayVerificationScreenState extends State<TakeawayVerificationScreen> {
  final controller = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TakeawayProvider>();
    final order = provider.findOrder(widget.orderId);
    return DetailPageScaffold(
      currentIndex: 3,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(title: 'Verify Pickup', subtitle: 'Confirm the order ID', showBack: true),
            const EmptySpace(20),
            Center(
              child: AppIconBadge(
                icon: order?.verified == true ? Icons.verified_rounded : Icons.verified_user_outlined,
                color: order?.verified == true ? AppColors.success : AppColors.info,
                size: 76,
                iconSize: 39,
              ),
            ),
            const EmptySpace(12),
            Center(child: Text(order?.verified == true ? 'Pickup Verified' : (order?.orderNumber.isNotEmpty == true ? order!.orderNumber : order?.id ?? ''), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink))),
            const EmptySpace(16),
            LabelField(label: 'Enter order ID', controller: controller, hint: order?.orderNumber.isNotEmpty == true ? order!.orderNumber : order?.id),
            const EmptySpace(14),
            if (order?.verified != true) ...[
              PrimaryButton(
                label: 'Verify Order ID',
                icon: Icons.verified_user_outlined,
                onPressed: order == null ? null : () => _verify(provider, order),
              ),
            ] else ...[
              PrimaryButton(
                label: _submitting ? 'Confirming...' : (order!.status == TakeawayWorkflowStatus.pickedUp ? 'Complete Order' : 'Confirm Handover'),
                icon: Icons.shopping_bag_outlined,
                onPressed: (_submitting || order == null) ? null : () => _confirmHandover(provider, order!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _verify(TakeawayProvider provider, TakeawayOrderModel order) async {
    final entered = controller.text.trim();
    if (entered.isEmpty) {
      showAppMessage(context, 'Enter the order ID.');
      return;
    }
    try {
      final message = await provider.verifyLiveOrderId(order.id, entered);
      if (!mounted) return;
      showAppMessage(context, message);
    } catch (e) {
      if (!mounted) return;
      showAppMessage(context, 'Verification failed. Please check the live order ID and try again.');
    }
  }

  Future<void> _confirmHandover(TakeawayProvider provider, TakeawayOrderModel order) async {
    if (order.status == TakeawayWorkflowStatus.pickedUp) {
      provider.complete(order.id);
      showAppMessage(context, '${order.orderNumber.isEmpty ? order.id : order.orderNumber} completed.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hand over order?'),
        content: const Text('Confirm that the order has been handed over to the customer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Confirm Handover')),
        ],
      ),
    );
    if (confirmed != true || !mounted || _submitting) return;
    setState(() => _submitting = true);
    try {
      final message = await provider.collectLiveByOrderId(order.id, controller.text.trim());
      if (!mounted) return;
      // The backend owns the final COLLECTED state. Close this page after success;
      // the caller refreshes the live list and the order moves to COMPLETED.
      Navigator.of(context).pop(message);
    } catch (e) {
      if (!mounted) return;
      await provider.load();
      if (!mounted) return;
      final current = provider.findOrder(order.id);
      if (current == null ||
          current.status == TakeawayWorkflowStatus.pickedUp ||
          current.status == TakeawayWorkflowStatus.completed) {
        Navigator.of(context).pop('Order completed successfully.');
        return;
      }
      final text = e.toString();
      // v46: surface the backend reason so payment/state problems are diagnosable
      // instead of always showing a generic handover error.
      showAppMessage(context, text.contains('409')
          ? 'Handover could not be completed because the live order state changed. Refresh the order and try again.'
          : 'Handover failed. Backend did not confirm the order.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class TakeawayHistoryScreen extends StatelessWidget {
  const TakeawayHistoryScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  Widget build(BuildContext context) {
    final history = context.watch<TakeawayProvider>().history;
    return DetailPageScaffold(
      currentIndex: 3,
      onRootSelected: onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(title: 'Takeaway History', subtitle: 'Completed, rejected, and cancelled orders', showBack: true),
            const EmptySpace(12),
            const SurfaceCard(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.date_range_outlined, size: 16, color: AppColors.body),
                  SizedBox(width: 8),
                  Text('Today', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  Spacer(),
                  Text('Change date', style: TextStyle(fontSize: 9, color: AppColors.primary)),
                ],
              ),
            ),
            const EmptySpace(12),
            ...history.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: TakeawayOrderCard(
                  order: order,
                  onDetails: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => TakeawayOrderDetailsScreen(orderId: order.id, onRootSelected: onRootSelected),
                  )),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JourneyTimeline extends StatelessWidget {
  const _JourneyTimeline({required this.order});

  final TakeawayOrderModel order;

  @override
  Widget build(BuildContext context) {
    final current = CustomerJourneyStatus.values.indexOf(order.journeyStatus);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Customer Journey', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 10),
          ...List.generate(CustomerJourneyStatus.values.length, (index) {
            final status = CustomerJourneyStatus.values[index];
            final reached = index <= current;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Icon(reached ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 17, color: reached ? AppColors.success : AppColors.border),
                    if (index < CustomerJourneyStatus.values.length - 1)
                      Container(width: 1.5, height: 22, color: reached ? AppColors.success : AppColors.border),
                  ],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(status.label, style: TextStyle(fontSize: 10, fontWeight: reached ? FontWeight.w600 : FontWeight.w400, color: reached ? AppColors.ink : AppColors.muted)),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _OrderTimeline extends StatelessWidget {
  const _OrderTimeline({required this.order});

  final TakeawayOrderModel order;

  @override
  Widget build(BuildContext context) {
    const stages = [
      TakeawayWorkflowStatus.newOrder,
      TakeawayWorkflowStatus.confirmed,
      TakeawayWorkflowStatus.waitingForCustomer,
      TakeawayWorkflowStatus.preparing,
      TakeawayWorkflowStatus.ready,
      TakeawayWorkflowStatus.pickedUp,
      TakeawayWorkflowStatus.completed,
    ];
    final current = stages.indexOf(order.status);
    final journey = CustomerJourneyStatus.values.indexOf(order.journeyStatus);
    final entries = [
      (time: order.orderTime.isNotEmpty ? order.orderTime : 'Step 1', label: 'Order placed', stage: 0, journey: -1),
      (time: 'Step 2', label: 'Restaurant confirmed', stage: 1, journey: -1),
      (time: 'Step 3', label: 'Waiting for customer', stage: 2, journey: -1),
      (time: 'Step 4', label: 'Customer Leaving Now', stage: 2, journey: 1),
      (time: 'Step 5', label: 'Preparing food', stage: 3, journey: -1),
      (time: 'Step 6', label: 'Customer nearby', stage: 3, journey: 3),
      (time: 'Step 7', label: 'Customer arrived', stage: 3, journey: 4),
      (time: 'Step 8', label: 'Ready for pickup', stage: 4, journey: -1),
      (time: 'Step 9', label: 'Picked up', stage: 5, journey: -1),
      (time: order.completedTime?.isNotEmpty == true ? order.completedTime! : 'Step 10', label: 'Completed', stage: 6, journey: -1),
    ];
    final terminal = order.status == TakeawayWorkflowStatus.cancelled ||
        order.status == TakeawayWorkflowStatus.rejected;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Order Timeline', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 10),
          if (terminal)
            StatusPill(
              label: order.status.label,
              color: AppColors.danger,
              background: AppColors.dangerSoft,
              icon: Icons.cancel_outlined,
            )
          else
            Column(
              children: List.generate(entries.length, (index) {
                final entry = entries[index];
                final reached = entry.journey >= 0
                    ? journey >= entry.journey
                    : current >= entry.stage;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 58,
                      child: Text(entry.time, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 8.5, color: reached ? AppColors.body : AppColors.muted)),
                    ),
                    Column(
                      children: [
                        Icon(reached ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 15, color: reached ? AppColors.success : AppColors.border),
                        if (index < entries.length - 1)
                          Container(width: 1.5, height: 19, color: reached ? AppColors.success : AppColors.border),
                      ],
                    ),
                    const SizedBox(width: 7),
                    Expanded(child: Text(entry.label, style: TextStyle(fontSize: 9.5, fontWeight: reached ? FontWeight.w600 : FontWeight.w400, color: reached ? AppColors.ink : AppColors.muted))),
                  ],
                );
              }),
            ),
        ],
      ),
    );
  }
}

Widget _buildTakeawayItemImage(String asset) {
  if (asset.startsWith('http://') || asset.startsWith('https://')) {
    return Image.network(
      asset,
      width: 42,
      height: 42,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _fallbackItemIcon(),
    );
  }
  if (asset.isNotEmpty && asset.startsWith('assets/')) {
    return Image.asset(
      asset,
      width: 42,
      height: 42,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _fallbackItemIcon(),
    );
  }
  return _fallbackItemIcon();
}

Widget _fallbackItemIcon() => Container(
  width: 42,
  height: 42,
  color: AppColors.peach,
  child: const Icon(Icons.fastfood_rounded, size: 20, color: AppColors.primary),
);

