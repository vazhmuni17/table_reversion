import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../widgets/ui_components.dart';
import '../models/takeaway_models.dart';

Color takeawayStatusColor(TakeawayWorkflowStatus status) => switch (status) {
      TakeawayWorkflowStatus.newOrder => const Color(0xFFFF6B00),
      TakeawayWorkflowStatus.confirmed => AppColors.info,
      TakeawayWorkflowStatus.waitingForCustomer => AppColors.warning,
      TakeawayWorkflowStatus.preparing => const Color(0xFFD97706),
      TakeawayWorkflowStatus.ready => const Color(0xFF2563EB),
      TakeawayWorkflowStatus.pickedUp => AppColors.purple,
      TakeawayWorkflowStatus.completed => const Color(0xFF059669),
      TakeawayWorkflowStatus.rejected => AppColors.danger,
      TakeawayWorkflowStatus.cancelled => AppColors.danger,
    };

Color journeyColor(CustomerJourneyStatus status) => switch (status) {
      CustomerJourneyStatus.notStarted => AppColors.body,
      CustomerJourneyStatus.leavingNow => AppColors.warning,
      CustomerJourneyStatus.onTheWay => AppColors.info,
      CustomerJourneyStatus.nearby => AppColors.purple,
      CustomerJourneyStatus.arrived => AppColors.success,
    };

class TakeawayMetricCard extends StatelessWidget {
  const TakeawayMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.caption = 'Now',
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 82,
      child: MetricCard(icon: icon, label: label, value: value, color: color, caption: caption),
    );
  }
}

class TakeawayOrderCard extends StatelessWidget {
  const TakeawayOrderCard({
    required this.order,
    required this.onDetails,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    super.key,
  });

  final TakeawayOrderModel order;
  final VoidCallback onDetails;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final color = takeawayStatusColor(order.status);
    return SurfaceCard(
      padding: EdgeInsets.zero,
      onTap: onDetails,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.horizontal(left: Radius.circular(12))),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusPill(
                          label: order.status.label.toUpperCase(),
                          color: color,
                          background: color.withValues(alpha: .10),
                        ),
                        const SizedBox(width: 7),
                        Expanded(child: Text(order.orderNumber.isEmpty ? order.id : order.orderNumber, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink))),
                        Text(order.orderTime, style: const TextStyle(fontSize: 9, color: AppColors.body)),
                        const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.body),
                      ],
                    ),
                    if (order.type == TakeawayOrderType.onTheWay) ...[
                      const SizedBox(height: 5),
                      const StatusPill(
                        label: 'ON-THE-WAY TAKEAWAY',
                        color: Color(0xFFB7791F),
                        background: Color(0xFFFFF3C4),
                        icon: Icons.near_me_outlined,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(order.customer, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)),
                              const SizedBox(height: 3),
                              Text('${order.itemCount} items  •  ${order.paymentStatus.label}', style: const TextStyle(fontSize: 9, color: AppColors.body)),
                              if (order.type == TakeawayOrderType.onTheWay) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.near_me_outlined, size: 12, color: journeyColor(order.journeyStatus)),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        '${order.journeyStatus.label}  •  ${order.distanceLabel}  •  ${order.etaMinutes} min',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 9, color: journeyColor(order.journeyStatus), fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_outlined, size: 12, color: AppColors.body),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        order.destination,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 8.5, color: AppColors.body),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Total', style: TextStyle(fontSize: 8.5, color: AppColors.body)),
                            Text('₹${order.total}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink)),
                            if (order.completedTime != null)
                              Text('Completed ${order.completedTime}', style: const TextStyle(fontSize: 8, color: AppColors.success)),
                          ],
                        ),
                      ],
                    ),
                    if (primaryLabel != null || secondaryLabel != null) ...[
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: onDetails,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.ink,
                                side: const BorderSide(color: AppColors.border),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('View Details', style: TextStyle(fontSize: 10)),
                            ),
                          ),
                          if (secondaryLabel != null) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: onSecondary,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: Text(secondaryLabel!, maxLines: 1, style: const TextStyle(fontSize: 10)),
                              ),
                            ),
                          ],
                          if (primaryLabel != null) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: FilledButton(
                                onPressed: onPrimary,
                                style: FilledButton.styleFrom(
                                  backgroundColor: color,
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: Text(primaryLabel!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
