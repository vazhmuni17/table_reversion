import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../widgets/ui_components.dart';
import '../models/diniticket_models.dart';

Color queueStatusColor(DiniTicketOrderStatus status) => switch (status) {
      DiniTicketOrderStatus.waiting => const Color(0xFFB7791F),
      DiniTicketOrderStatus.preparing => AppColors.warning,
      DiniTicketOrderStatus.ready => AppColors.success,
      DiniTicketOrderStatus.called => const Color(0xFF0F8A6A),
      DiniTicketOrderStatus.collected => AppColors.success,
      DiniTicketOrderStatus.completed => const Color(0xFF0F8A6A),
      DiniTicketOrderStatus.cancelled => AppColors.danger,
      DiniTicketOrderStatus.noShow => AppColors.body,
    };

Color queueStatusBackground(DiniTicketOrderStatus status) =>
    queueStatusColor(status).withValues(alpha: 0.10);

String queueActionLabel(DiniTicketOrderStatus status) => switch (status) {
      DiniTicketOrderStatus.waiting => 'Start Preparing',
      DiniTicketOrderStatus.preparing => 'Mark Ready',
      DiniTicketOrderStatus.ready => 'Call Token',
      DiniTicketOrderStatus.called => 'Mark Collected',
      DiniTicketOrderStatus.collected => 'Complete',
      _ => 'View Details',
    };

class DiniTicketOrderCard extends StatelessWidget {
  const DiniTicketOrderCard({
    required this.order,
    required this.onTap,
    this.onAction,
    this.onCancel,
    super.key,
  });

  final DiniTicketOrder order;
  final VoidCallback onTap;
  final VoidCallback? onAction;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final color = queueStatusColor(order.status);
    return SurfaceCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
              ),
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
                          background: queueStatusBackground(order.status),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Token ${formatDiniTicketTokenNumber(order.tokenNumber)}  •  ${order.id}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink),
                          ),
                        ),
                        Text(order.preBookTime, style: const TextStyle(fontSize: 9, color: AppColors.body)),
                        const Icon(Icons.chevron_right_rounded, size: 17, color: AppColors.body),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(order.customerName, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)),
                              const SizedBox(height: 3),
                              Text('${order.itemCount} items  •  Expected ${order.preBookTime}', style: const TextStyle(fontSize: 9, color: AppColors.body)),
                              const SizedBox(height: 4),
                              StatusPill(
                                label: 'Customer: ${order.customerStatus.label}',
                                color: order.customerStatus == DiniTicketCustomerStatus.arrived ? AppColors.success : AppColors.info,
                                background: order.customerStatus == DiniTicketCustomerStatus.arrived ? AppColors.successSoft : AppColors.infoSoft,
                                icon: Icons.directions_walk_rounded,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('₹${order.amount}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink)),
                            Text(order.paymentStatus.label, style: const TextStyle(fontSize: 8.5, color: AppColors.success, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ],
                    ),
                    if (onAction != null) ...[
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: onTap,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.ink,
                                side: const BorderSide(color: AppColors.border),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('View Details', style: TextStyle(fontSize: 10)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              onPressed: onAction,
                              style: FilledButton.styleFrom(
                                backgroundColor: color,
                                foregroundColor: Colors.white,
                                visualDensity: VisualDensity.compact,
                              ),
                              child: Text(queueActionLabel(order.status), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10)),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (onCancel != null) ...[
                      const SizedBox(height: 2),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: onCancel,
                          style: TextButton.styleFrom(foregroundColor: AppColors.danger, visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.cancel_outlined, size: 14),
                          label: const Text('Cancel pre-order', style: TextStyle(fontSize: 9)),
                        ),
                      ),
                    ],
                    if (order.status.isHistory) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Created ${order.orderedAt}  •  Collected ${order.completedAt ?? '—'}',
                        style: const TextStyle(fontSize: 8.5, color: AppColors.muted),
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

class QueueSummaryCard extends StatelessWidget {
  const QueueSummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 86,
      child: MetricCard(
        icon: icon,
        label: label,
        value: value,
        color: color,
        caption: 'Now',
      ),
    );
  }
}
