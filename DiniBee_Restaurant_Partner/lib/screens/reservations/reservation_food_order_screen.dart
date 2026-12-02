import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../models/app_models.dart';
import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';
import '../orders/order_details_screen.dart';

class ReservationFoodOrderScreen extends StatefulWidget {
  const ReservationFoodOrderScreen({
    required this.reservationId,
    required this.onRootSelected,
    super.key,
  });

  final String reservationId;
  final ValueChanged<int> onRootSelected;

  @override
  State<ReservationFoodOrderScreen> createState() =>
      _ReservationFoodOrderScreenState();
}

class _ReservationFoodOrderScreenState
    extends State<ReservationFoodOrderScreen> {
  bool _refreshing = false;

  Future<void> _refresh(RestaurantOperationsProvider provider) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await provider.load();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RestaurantOperationsProvider>();
    final reservation = provider.findReservation(widget.reservationId);
    final orders = provider.foodOrders
        .where((order) => order.bookingId == widget.reservationId)
        .toList(growable: false);

    return DetailPageScaffold(
      currentIndex: 2,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        padding: const EdgeInsets.fromLTRB(16, 32, 16, 20),
        child: reservation == null
            ? const Center(child: Text('Reservation not found.'))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppHeader(
                    title: 'Booking Food Order',
                    subtitle: '${reservation.name} · ${reservation.id}',
                    showBack: true,
                    actions: [
                      IconButton(
                        tooltip: 'Refresh',
                        onPressed: _refreshing ? null : () => _refresh(provider),
                        icon: _refreshing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh_rounded, size: 21),
                      ),
                    ],
                  ),
                  const EmptySpace(10),
                  _ReservationSummary(reservation: reservation),
                  const EmptySpace(12),
                  Row(
                    children: [
                      const Text(
                        'Food Orders',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${orders.length} ${orders.length == 1 ? 'order' : 'orders'}',
                        style: const TextStyle(fontSize: 10, color: AppColors.body),
                      ),
                    ],
                  ),
                  const EmptySpace(8),
                  if (orders.isEmpty)
                    const SurfaceCard(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 26),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.room_service_outlined,
                                  size: 30, color: AppColors.muted),
                              SizedBox(height: 8),
                              Text(
                                'No live food orders found for this booking.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.body,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    ...orders.map(
                      (order) => Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: _FoodOrderCard(
                          order: order,
                          onView: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => OrderDetailsScreen(
                                  orderId: order.id,
                                  onRootSelected: widget.onRootSelected,
                                ),
                              ),
                            );
                            if (mounted) await _refresh(provider);
                          },
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _ReservationSummary extends StatelessWidget {
  const _ReservationSummary({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  reservation.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              StatusPill.reservation(reservation.status),
            ],
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _meta(Icons.confirmation_number_outlined, reservation.id),
              _meta(Icons.table_restaurant_outlined, reservation.table),
              _meta(Icons.schedule_outlined, reservation.time),
              _meta(Icons.people_outline_rounded, '${reservation.guests} guests'),
            ],
          ),
          const Divider(height: 18),
          Row(
            children: [
              const Text('Current Bill',
                  style: TextStyle(fontSize: 10, color: AppColors.body)),
              const Spacer(),
              Text(
                '₹${reservation.paymentAmount}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String value) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.body),
          const SizedBox(width: 4),
          Text(value,
              style: const TextStyle(fontSize: 9.5, color: AppColors.body)),
        ],
      );
}

class _FoodOrderCard extends StatelessWidget {
  const _FoodOrderCard({required this.order, required this.onView});

  final FoodOrder order;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Order ${order.id}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              StatusPill(
                label: order.status.label,
                color: order.status.color,
                background: order.status.background,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${order.itemCount} items · ${order.time} · ${order.paymentStatus.label}',
            style: const TextStyle(fontSize: 9.5, color: AppColors.body),
          ),
          if (order.items.isNotEmpty) ...[
            const Divider(height: 16),
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantity} × ${item.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, color: AppColors.ink),
                      ),
                    ),
                    Text(
                      '₹${item.total}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const Divider(height: 16),
          Row(
            children: [
              const Text('Total',
                  style: TextStyle(fontSize: 10, color: AppColors.body)),
              const Spacer(),
              Text(
                '₹${order.total}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onView,
              icon: const Icon(Icons.visibility_outlined, size: 17),
              label: const Text('View Order Details'),
            ),
          ),
        ],
      ),
    );
  }
}
