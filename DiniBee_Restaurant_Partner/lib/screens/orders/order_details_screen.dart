import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/app_theme.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../models/app_models.dart';
import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';

class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({
    required this.orderId,
    required this.onRootSelected,
    super.key,
  });

  final String orderId;
  final ValueChanged<int> onRootSelected;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  bool _combinedView = true;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RestaurantOperationsProvider>();
    final order = provider.findFoodOrder(widget.orderId);
    return DetailPageScaffold(
      currentIndex: 1,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: order == null
            ? const Center(child: Text('Food order not found.'))
            : _content(context, provider, order),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    RestaurantOperationsProvider provider,
    FoodOrder order,
  ) {
    final items = order.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppHeader(
          title: 'Food Order Details',
          subtitle: '${order.id} · ${order.bookingId}',
          showBack: true,
          actions: [
            IconButton(
              tooltip: 'Print order',
              onPressed: () => _downloadBill(context, order),
              icon: const Icon(Icons.print_outlined, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: [
            StatusPill(
              label: order.bookingType.label,
              color: order.bookingType.color,
              background: order.bookingType.color.withValues(alpha: .10),
              icon: order.bookingType.icon,
            ),
            StatusPill(
              label: order.status.label,
              color: order.status.color,
              background: order.status.background,
            ),
            StatusPill(
              label: order.paymentStatus.label,
              color: order.paymentStatus.color,
              background: order.paymentStatus.background,
            ),
          ],
        ),
        const EmptySpace(12),
        SurfaceCard(
          child: Row(
            children: [
              AppIconBadge(icon: order.bookingType.icon, color: order.bookingType.color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.customer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                    Text(
                      '${order.bookingType.label} booking · ${order.guests} guests',
                      style: const TextStyle(fontSize: 9, color: AppColors.body),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _callCustomer(context, order.customerPhone),
                icon: const Icon(Icons.call_outlined,
                    size: 18, color: AppColors.primary),
              ),
            ],
          ),
        ),
        const EmptySpace(9),
        _OrderFacts(order: order),
        const EmptySpace(9),
        if (order.bookingType != BookingType.regular)
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                const ButtonSegment(value: true, label: Text('Combined Order')),
                ButtonSegment(
                  value: false,
                  label: Text(
                    order.bookingType == BookingType.group
                        ? 'Guest-wise'
                        : 'Participant-wise',
                  ),
                ),
              ],
              selected: <bool>{_combinedView},
              onSelectionChanged: (value) =>
                  setState(() => _combinedView = value.first),
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 9)),
              ),
            ),
          ),
        if (order.bookingType != BookingType.regular) const EmptySpace(9),
        SurfaceCard(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Order Items (${order.itemCount})',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
              const Divider(height: 18),
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: item.asset.startsWith('http')
                            ? Image.network(item.asset, width: 38, height: 38, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const SizedBox(width: 38, height: 38, child: Icon(Icons.fastfood_rounded)))
                            : item.asset.isNotEmpty
                                ? Image.asset(item.asset, width: 38, height: 38, fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const SizedBox(width: 38, height: 38, child: Icon(Icons.fastfood_rounded)))
                                : const SizedBox(width: 38, height: 38, child: Icon(Icons.fastfood_rounded)),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${item.name} × ${item.quantity}',
                                style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink)),
                            if (!_combinedView && item.owner.isNotEmpty)
                              Text(item.owner,
                                  style: const TextStyle(
                                      fontSize: 8, color: AppColors.body)),
                            if (item.instructions.isNotEmpty)
                              Text(item.instructions,
                                  style: const TextStyle(
                                      fontSize: 8, color: AppColors.warning)),
                          ],
                        ),
                      ),
                      Text('₹${item.total}',
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink)),
                    ],
                  ),
                ),
              ),
              const Divider(height: 18),
              _PriceRow(label: 'Subtotal', value: order.total),
              const SizedBox(height: 6),
              _PriceRow(
                  label: 'Tax', value: (order.total * .12).round()),
              const SizedBox(height: 6),
              _PriceRow(
                label: 'Total',
                value: (order.total * 1.12).round(),
                bold: true,
              ),
            ],
          ),
        ),
        if (order.specialInstructions.isNotEmpty) ...[
          const EmptySpace(9),
          SurfaceCard(
            child: Row(
              children: [
                const Icon(Icons.speaker_notes_outlined,
                    size: 18, color: AppColors.warning),
                const SizedBox(width: 9),
                Expanded(
                  child: Text('Special instructions: ${order.specialInstructions}',
                      style: const TextStyle(
                          fontSize: 9.5, color: AppColors.body)),
                ),
              ],
            ),
          ),
        ],
        const EmptySpace(12),
        _OrderActions(
          order: order,
          onPrint: () => _downloadBill(context, order),
          onStatus: (status) {
            provider.setFoodOrderStatus(order.id, status);
            showAppMessage(context, 'Order updated to ${status.label}.');
          },
        ),
      ],
    );
  }
  Future<void> _callCustomer(BuildContext context, String phone) async {
    final value = phone.trim();
    if (value.isEmpty) {
      showAppMessage(context, 'Customer phone number is not available.');
      return;
    }
    final uri = Uri(scheme: 'tel', path: value);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) showAppMessage(context, 'Unable to open the phone dialer.');
    }
  }

  Future<void> _downloadBill(BuildContext context, FoodOrder order) async {
    try {
      final doc = pw.Document();
      final items = order.items;
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Padding(
          padding: const pw.EdgeInsets.all(24),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('DiniBee Restaurant - Bill', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Text('Order: ${order.id}'),
            pw.Text('Customer: ${order.customer}'),
            if (order.customerPhone.isNotEmpty) pw.Text('Phone: ${order.customerPhone}'),
            pw.Text('Table: ${order.table}    Guests: ${order.guests}'),
            pw.SizedBox(height: 16),
            pw.Table.fromTextArray(
              headers: const ['Item', 'Qty', 'Price', 'Amount'],
              data: items.map((i) => [i.name, '${i.quantity}', 'INR ${i.price}', 'INR ${i.total}']).toList(),
            ),
            pw.SizedBox(height: 14),
            pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text('Total: INR ${order.total}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold))),
          ]),
        ),
      ));
      final bytes = await doc.save();
      await Printing.sharePdf(bytes: bytes, filename: 'DiniBee_Bill_${order.id}.pdf');
      if (context.mounted) showAppMessage(context, 'Bill PDF generated.');
    } catch (_) {
      if (context.mounted) showAppMessage(context, 'Failed to generate bill PDF.');
    }
  }
}

class _OrderFacts extends StatelessWidget {
  const _OrderFacts({required this.order});
  final FoodOrder order;

  @override
  Widget build(BuildContext context) {
    final facts = <({IconData icon, String label, String value})>[
      (icon: Icons.table_restaurant_outlined, label: 'Table', value: order.table),
      (icon: Icons.groups_2_outlined, label: 'Guests', value: '${order.guests}'),
      (icon: Icons.schedule_outlined, label: 'Time', value: order.time),
      (icon: Icons.payments_outlined, label: 'Payment', value: order.paymentStatus.label),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 350 ? 2 : 4;
        final width = (constraints.maxWidth - (columns - 1) * 7) / columns;
        return Wrap(
          spacing: 7,
          runSpacing: 7,
          children: facts
              .map(
                (fact) => SizedBox(
                  width: width,
                  child: SurfaceCard(
                    padding: const EdgeInsets.all(9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(fact.icon, size: 15, color: AppColors.body),
                        const SizedBox(height: 5),
                        Text(fact.label,
                            style: const TextStyle(
                                fontSize: 8, color: AppColors.body)),
                        Text(fact.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink)),
                      ],
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.label, required this.value, this.bold = false});
  final String label;
  final int value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 12 : 9.5,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: AppColors.ink,
    );
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text('₹$value', style: style),
      ],
    );
  }
}

class _OrderActions extends StatelessWidget {
  const _OrderActions({required this.order, required this.onStatus, required this.onPrint});
  final FoodOrder order;
  final ValueChanged<OrderStatus> onStatus;
  final VoidCallback onPrint;

  @override
  Widget build(BuildContext context) {
    final next = switch (order.status) {
      OrderStatus.newOrder || OrderStatus.pending => OrderStatus.accepted,
      OrderStatus.accepted => OrderStatus.preparing,
      OrderStatus.preparing => OrderStatus.ready,
      OrderStatus.ready => OrderStatus.served,
      OrderStatus.served => OrderStatus.completed,
      OrderStatus.completed => null,
    };
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        OutlinedButton.icon(
          onPressed: () => showAppMessage(context, 'Order editor opened.'),
          icon: const Icon(Icons.edit_outlined, size: 15),
          label: const Text('Edit Order', style: TextStyle(fontSize: 9.5)),
        ),
        OutlinedButton.icon(
          onPressed: onPrint,
          icon: const Icon(Icons.print_outlined, size: 15),
          label: const Text('Print Bill', style: TextStyle(fontSize: 9.5)),
        ),
        if (next != null)
          FilledButton.icon(
            onPressed: () => onStatus(next),
            icon: const Icon(Icons.arrow_forward_rounded, size: 15),
            label: Text(
              next.label,
              style: const TextStyle(fontSize: 9.5),
            ),
          ),
      ],
    );
  }
}
