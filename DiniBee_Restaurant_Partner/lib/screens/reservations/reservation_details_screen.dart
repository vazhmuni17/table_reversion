import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/restaurant/data/restaurant_operations_service.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../models/app_models.dart';
import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';
import 'reservation_food_order_screen.dart';

class ReservationDetailsScreen extends StatefulWidget {
  const ReservationDetailsScreen({
    required this.reservationId,
    required this.onRootSelected,
    super.key,
  });

  final String reservationId;
  final ValueChanged<int> onRootSelected;

  @override
  State<ReservationDetailsScreen> createState() =>
      _ReservationDetailsScreenState();
}

class _ReservationDetailsScreenState extends State<ReservationDetailsScreen> {
  int _selectedTab = 0;
  bool _combinedView = true;
  bool _orderingOpen = true;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RestaurantOperationsProvider>();
    final reservation = provider.findReservation(widget.reservationId);

    return DetailPageScaffold(
      currentIndex: 4,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: reservation == null
            ? const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: Text('Reservation not found.')),
              )
            : _buildContent(context, provider, reservation),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    RestaurantOperationsProvider provider,
    Reservation reservation,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppHeader(
          title: '${reservation.type.label} Booking',
          subtitle: reservation.id,
          showBack: true,
          actions: [
            if (reservation.status == ReservationStatus.pending || reservation.status == ReservationStatus.confirmed)
              IconButton(
                tooltip: 'Edit booking',
                onPressed: () => _editBooking(context, provider, reservation),
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
          ],
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: [
            StatusPill.reservation(reservation.status),
            StatusPill(
              label: reservation.type.label,
              color: reservation.type.color,
              background: reservation.type.color.withValues(alpha: 0.10),
              icon: reservation.type.icon,
            ),
            StatusPill(
              label: reservation.paymentStatus.label,
              color: reservation.paymentStatus.color,
              background: reservation.paymentStatus.background,
            ),
          ],
        ),
        const EmptySpace(12),
        _IdentityCard(reservation: reservation),
        const EmptySpace(10),
        _FactGrid(reservation: reservation),
        if (reservation.type == BookingType.regular) ...[
          const EmptySpace(10),
          _RegularInformation(reservation: reservation),
        ] else ...[
          const EmptySpace(10),
          _ProgressSummary(reservation: reservation),
          const EmptySpace(10),
          _detailTabs(reservation),
          const EmptySpace(10),
          if (reservation.type == BookingType.group)
            _groupTab(context, provider, reservation)
          else
            _corporateTab(context, provider, reservation),
          if (reservation.type == BookingType.group) ...[
            const SizedBox(height: 9),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _CompactAction(
                  label: _orderingOpen ? 'Close Ordering' : 'Reopen Ordering',
                  icon: _orderingOpen
                      ? Icons.lock_outline_rounded
                      : Icons.lock_open_rounded,
                  onPressed: () {
                    setState(() => _orderingOpen = !_orderingOpen);
                    showAppMessage(
                      context,
                      _orderingOpen
                          ? 'Guest ordering reopened.'
                          : 'Guest ordering closed.',
                    );
                  },
                ),
                _CompactAction(
                  label: 'Send Combined Order',
                  icon: Icons.soup_kitchen_outlined,
                  filled: true,
                  onPressed: () => showAppMessage(
                    context,
                    'Combined group order sent to kitchen.',
                  ),
                ),
              ],
            ),
          ],
        ],
        const EmptySpace(10),
        _BookingTimeline(status: reservation.status),
        const EmptySpace(12),
        _BookingActions(
          reservation: reservation,
          onStatus: (status) async {
            final error = await provider.setReservationStatus(reservation.id, status);
            if (!context.mounted) return;
            showAppMessage(
              context,
              error == null ? 'Booking updated to ${status.label.toLowerCase()}.' : error,
            );
          },
          onAssignTable: () => _assignTable(context, provider, reservation),
          onEditBooking: () => _editBooking(context, provider, reservation),
          onViewFoodOrder: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ReservationFoodOrderScreen(
                  reservationId: reservation.id,
                  onRootSelected: widget.onRootSelected,
                ),
              ),
            );
            if (context.mounted) {
              await provider.load();
            }
          },
        ),
      ],
    );
  }

  Widget _detailTabs(Reservation reservation) {
    final labels = reservation.type == BookingType.group
        ? const <String>['Guests', 'Combined Order', 'Payment']
        : const <String>[
            'Participants',
            'Combined Order',
            'Budget',
            'Billing & Invoice',
          ];
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) => ChoiceChip(
          selected: _selectedTab == index,
          showCheckmark: false,
          label: Text(labels[index], style: const TextStyle(fontSize: 9.5)),
          selectedColor: AppColors.peach,
          side: BorderSide(
            color: _selectedTab == index
                ? AppColors.primary
                : AppColors.border,
          ),
          onSelected: (_) => setState(() => _selectedTab = index),
        ),
      ),
    );
  }

  Widget _groupTab(
    BuildContext context,
    RestaurantOperationsProvider provider,
    Reservation reservation,
  ) {
    return switch (_selectedTab) {
      0 => _MembersPanel(
          title: 'Group Guests',
          members: provider.membersFor(reservation),
          corporate: false,
        ),
      1 => _CombinedOrderPanel(
          items: provider.combinedOrderFor(reservation),
          total: reservation.paymentAmount,
          combinedView: _combinedView,
          onViewChanged: (value) => setState(() => _combinedView = value),
          onSendToKitchen: () =>
              showAppMessage(context, 'Combined group order sent to kitchen.'),
        ),
      _ => _GroupPaymentPanel(
          members: provider.membersFor(reservation),
          total: reservation.paymentAmount,
        ),
    };
  }

  Widget _corporateTab(
    BuildContext context,
    RestaurantOperationsProvider provider,
    Reservation reservation,
  ) {
    return switch (_selectedTab) {
      0 => _MembersPanel(
          title: 'Corporate Participants',
          members: provider.membersFor(reservation),
          corporate: true,
        ),
      1 => _CombinedOrderPanel(
          items: provider.combinedOrderFor(reservation),
          total: reservation.paymentAmount,
          showTaxBreakdown: true,
          alternateLabel: 'Participant-wise',
          combinedView: _combinedView,
          onViewChanged: (value) => setState(() => _combinedView = value),
          onSendToKitchen: () => showAppMessage(
            context,
            'Corporate combined order sent to kitchen.',
          ),
        ),
      2 => _BudgetPanel(reservation: reservation),
      _ => _CorporateBillingPanel(reservation: reservation),
    };
  }

  Future<void> _assignTable(
    BuildContext context,
    RestaurantOperationsProvider provider,
    Reservation reservation,
  ) async {
    List<LiveTableOption> tables;
    try {
      tables = await provider.liveTables();
    } catch (_) {
      if (context.mounted) showAppMessage(context, 'Unable to load live restaurant tables.');
      return;
    }
    if (!context.mounted) return;
    if (tables.isEmpty) {
      showAppMessage(context, 'No active tables are available in the database.');
      return;
    }
    LiveTableOption selected = tables.firstWhere(
      (t) => t.id == reservation.tableId,
      orElse: () => tables.first,
    );
    final table = await showDialog<LiveTableOption>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Assign live table'),
          content: DropdownButtonFormField<String>(
            value: selected.id,
            isExpanded: true,
            items: tables.map((t) => DropdownMenuItem(value: t.id, child: Text(t.label))).toList(),
            onChanged: (value) {
              if (value == null) return;
              setDialogState(() => selected = tables.firstWhere((t) => t.id == value));
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, selected), child: const Text('Assign')),
          ],
        ),
      ),
    );
    if (table == null || !context.mounted) return;
    final ok = await provider.assignTableLive(reservation.id, table);
    if (!context.mounted) return;
    showAppMessage(context, ok ? '${table.label} assigned.' : 'Unable to assign this table. It may already be occupied.');
  }

  Future<void> _editBooking(
    BuildContext context,
    RestaurantOperationsProvider provider,
    Reservation reservation,
  ) async {
    List<LiveTableOption> tables;
    try { tables = await provider.liveTables(); } catch (_) { tables = const <LiveTableOption>[]; }
    if (!context.mounted) return;
    var selectedTableId = reservation.tableId.isNotEmpty
        ? reservation.tableId
        : (tables.isNotEmpty ? tables.first.id : '');
    var selected = DateTime.tryParse(reservation.startsAt)?.toLocal() ?? DateTime.now();
    final guests = TextEditingController(text: '${reservation.guests}');
    final request = TextEditingController(text: reservation.specialRequest);
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit booking'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (tables.isNotEmpty) DropdownButtonFormField<String>(
                  value: tables.any((t) => t.id == selectedTableId) ? selectedTableId : tables.first.id,
                  decoration: const InputDecoration(labelText: 'Table'),
                  items: tables.map((t) => DropdownMenuItem(value: t.id, child: Text(t.label))).toList(),
                  onChanged: (v) { if (v != null) setDialogState(() => selectedTableId = v); },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Date & time'),
                  controller: TextEditingController(text: '${selected.year}-${selected.month.toString().padLeft(2,'0')}-${selected.day.toString().padLeft(2,'0')} ${selected.hour.toString().padLeft(2,'0')}:${selected.minute.toString().padLeft(2,'0')}'),
                  onTap: () async {
                    final d = await showDatePicker(context: context, firstDate: DateTime.now().subtract(const Duration(days: 1)), lastDate: DateTime.now().add(const Duration(days: 365)), initialDate: selected);
                    if (d == null || !context.mounted) return;
                    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(selected));
                    if (t == null) return;
                    setDialogState(() => selected = DateTime(d.year,d.month,d.day,t.hour,t.minute));
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: guests, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Guests')),
                const SizedBox(height: 10),
                TextField(controller: request, maxLines: 3, decoration: const InputDecoration(labelText: 'Special request')),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'tableId': selectedTableId,
                'startsAt': selected.toUtc().toIso8601String(),
                'guests': int.tryParse(guests.text) ?? reservation.guests,
                'specialRequest': request.text,
              }),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    guests.dispose(); request.dispose();
    if (result == null || !context.mounted) return;
    final ok = await provider.editReservationLive(
      reservation.id,
      tableId: result['tableId'] as String,
      startsAt: result['startsAt'] as String,
      guests: result['guests'] as int,
      specialRequest: result['specialRequest'] as String,
    );
    if (!context.mounted) return;
    showAppMessage(context, ok ? 'Booking updated with live table availability.' : 'Unable to edit booking. The selected table/time may be unavailable.');
  }

}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final personLabel = switch (reservation.type) {
      BookingType.regular => 'Customer',
      BookingType.group => 'Host / Group',
      BookingType.corporate => 'Company / Contact',
    };
    return SurfaceCard(
      child: Row(
        children: [
          AppIconBadge(
            icon: reservation.type.icon,
            color: reservation.type.color,
            size: 44,
            iconSize: 22,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  personLabel,
                  style: const TextStyle(fontSize: 8.5, color: AppColors.body),
                ),
                Text(
                  reservation.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  '${reservation.phone} · ${reservation.email}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 9, color: AppColors.body),
                ),
                if (reservation.event.isNotEmpty)
                  Text(
                    reservation.event,
                    style: const TextStyle(
                      fontSize: 9,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Call',
            onPressed: () => showAppMessage(context, 'Calling contact…'),
            icon: const Icon(Icons.call_outlined,
                size: 19, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _FactGrid extends StatelessWidget {
  const _FactGrid({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final facts = <({IconData icon, String label, String value})>[
      (icon: Icons.calendar_today_outlined, label: 'Date', value: reservation.date),
      (icon: Icons.schedule_outlined, label: 'Time', value: reservation.time),
      (icon: Icons.groups_2_outlined, label: 'Guests', value: '${reservation.guests}'),
      (icon: Icons.table_restaurant_outlined, label: 'Table / Area', value: '${reservation.table} · ${reservation.area}'),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 360 ? 2 : 4;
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
                        Text(
                          fact.label,
                          style: const TextStyle(fontSize: 8, color: AppColors.body),
                        ),
                        Text(
                          fact.value,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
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

class _RegularInformation extends StatelessWidget {
  const _RegularInformation({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.speaker_notes_outlined,
            label: 'Special Request',
            value: reservation.specialRequest.isEmpty
                ? 'No special request'
                : reservation.specialRequest,
          ),
          const Divider(),
          _InfoRow(
            icon: Icons.room_service_outlined,
            label: 'Pre-order Food',
            value: reservation.preOrderItems.isEmpty
                ? 'No pre-order'
                : '${reservation.preOrderItems.length} items',
          ),
          const Divider(),
          _InfoRow(
            icon: Icons.credit_card_outlined,
            label: 'Payment',
            value:
                '${reservation.paymentStatus.label} · ₹${reservation.paymentAmount}',
          ),
          const Divider(),
          const _InfoRow(
            icon: Icons.qr_code_scanner_rounded,
            label: 'Check-in',
            value: 'Booking ID or QR verification',
          ),
        ],
      ),
    );
  }
}

class _ProgressSummary extends StatelessWidget {
  const _ProgressSummary({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final cards = <({String label, String value, Color color})>[
      (
        label: reservation.type == BookingType.group
            ? 'Guests Joined'
            : 'Participants Joined',
        value: '${reservation.joinedCount} / ${reservation.guests}',
        color: AppColors.info,
      ),
      (
        label: 'Orders Submitted',
        value: '${reservation.ordersSubmitted} / ${reservation.guests}',
        color: AppColors.warning,
      ),
      (
        label: 'Payment',
        value: reservation.paymentStatus.label,
        color: reservation.paymentStatus.color,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth < 330
            ? constraints.maxWidth
            : (constraints.maxWidth - 14) / 3;
        return Wrap(
          spacing: 7,
          runSpacing: 7,
          children: cards
              .map(
                (card) => SizedBox(
                  width: width,
                  child: SurfaceCard(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(card.label,
                            style: const TextStyle(
                                fontSize: 8.5, color: AppColors.body)),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            card.value,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: card.color,
                            ),
                          ),
                        ),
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

class _MembersPanel extends StatelessWidget {
  const _MembersPanel({
    required this.title,
    required this.members,
    required this.corporate,
  });

  final String title;
  final List<BookingMember> members;
  final bool corporate;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$title (${members.length})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => showAppMessage(context, 'Invite resent.'),
                icon: const Icon(Icons.send_outlined, size: 14),
                label: const Text('Remind', style: TextStyle(fontSize: 9)),
              ),
            ],
          ),
          ...members.map(
            (member) => Column(
              children: [
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: AppColors.peachSoft,
                        child: Text(
                          member.name.characters.first,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              member.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              corporate
                                  ? '${member.department} · ${member.attendance}'
                                  : '${member.role} · ${member.invitationStatus}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 8.5, color: AppColors.body),
                            ),
                            Text(
                              member.orderStatus,
                              style: TextStyle(
                                fontSize: 8,
                                color: member.orderStatus == 'Order Submitted'
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (member.amount > 0)
                        Text(
                          '₹${member.amount}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert_rounded, size: 18),
                        onSelected: (value) =>
                            showAppMessage(context, '$value: ${member.name}'),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                              value: 'View order', child: Text('View order')),
                          PopupMenuItem(value: 'Remind', child: Text('Remind')),
                          PopupMenuItem(
                              value: 'Resend invite', child: Text('Resend invite')),
                          PopupMenuItem(value: 'Remove', child: Text('Remove')),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CombinedOrderPanel extends StatelessWidget {
  const _CombinedOrderPanel({
    required this.items,
    required this.total,
    required this.combinedView,
    required this.onViewChanged,
    required this.onSendToKitchen,
    this.showTaxBreakdown = false,
    this.alternateLabel = 'Guest-wise',
  });

  final List<OrderLineItem> items;
  final int total;
  final bool combinedView;
  final ValueChanged<bool> onViewChanged;
  final VoidCallback onSendToKitchen;
  final bool showTaxBreakdown;
  final String alternateLabel;

  @override
  Widget build(BuildContext context) {
    final itemCount = items.fold<int>(0, (sum, item) => sum + item.quantity);
    final subtotal = showTaxBreakdown ? (total / 1.12).round() : total;
    final tax = total - subtotal;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Combined Order',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<bool>(
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 8)),
                ),
                segments: [
                  const ButtonSegment(value: true, label: Text('Combined')),
                  ButtonSegment(value: false, label: Text(alternateLabel)),
                ],
                selected: <bool>{combinedView},
                onSelectionChanged: (value) => onViewChanged(value.first),
              ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Individual carts remain separate. This is a read-only restaurant view.',
            style: TextStyle(fontSize: 8.5, color: AppColors.body),
          ),
          const Divider(height: 18),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      item.asset,
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.name} × ${item.quantity}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        if (!combinedView && item.owner.isNotEmpty)
                          Text(
                            item.owner,
                            style: const TextStyle(
                                fontSize: 8, color: AppColors.body),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    '₹${item.total}',
                    style: const TextStyle(fontSize: 9.5, color: AppColors.ink),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 18),
          _OrderSummaryRow(label: 'Total Items', value: '$itemCount'),
          if (showTaxBreakdown) ...[
            const SizedBox(height: 5),
            _OrderSummaryRow(label: 'Subtotal', value: '₹$subtotal'),
            const SizedBox(height: 5),
            _OrderSummaryRow(label: 'Tax', value: '₹$tax'),
          ],
          const SizedBox(height: 5),
          _OrderSummaryRow(label: 'Total', value: '₹$total', emphasized: true),
          const SizedBox(height: 10),
          PrimaryButton(
            label: 'Send to Kitchen',
            icon: Icons.soup_kitchen_outlined,
            onPressed: onSendToKitchen,
          ),
        ],
      ),
    );
  }
}

class _OrderSummaryRow extends StatelessWidget {
  const _OrderSummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: emphasized ? 13 : 9,
      fontWeight: emphasized ? FontWeight.w700 : FontWeight.w400,
      color: emphasized ? AppColors.ink : AppColors.body,
    );
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
  }
}

class _GroupPaymentPanel extends StatelessWidget {
  const _GroupPaymentPanel({required this.members, required this.total});

  final List<BookingMember> members;
  final int total;

  @override
  Widget build(BuildContext context) {
    final paid = members
        .where((member) => member.orderStatus == 'Order Submitted')
        .fold<int>(0, (sum, member) => sum + member.amount);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Group Payment',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Host pays · Individual guest pay · Split equally · Pay at restaurant',
            style: TextStyle(fontSize: 8.5, color: AppColors.body),
          ),
          const Divider(height: 18),
          ...members.where((member) => member.amount > 0).map(
                (member) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(member.name,
                            style: const TextStyle(
                                fontSize: 10, color: AppColors.ink)),
                      ),
                      Text('₹${member.amount}',
                          style: const TextStyle(
                              fontSize: 10, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 9),
                      StatusPill(
                        label: member.orderStatus == 'Order Submitted'
                            ? 'Paid'
                            : 'Pending',
                        color: member.orderStatus == 'Order Submitted'
                            ? AppColors.success
                            : AppColors.warning,
                        background: member.orderStatus == 'Order Submitted'
                            ? AppColors.successSoft
                            : AppColors.warningSoft,
                      ),
                    ],
                  ),
                ),
              ),
          const Divider(height: 18),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _Amount(label: 'Total', value: total),
              _Amount(label: 'Paid', value: paid, color: AppColors.success),
              _Amount(
                label: 'Pending',
                value: total - paid,
                color: AppColors.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetPanel extends StatelessWidget {
  const _BudgetPanel({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final fraction = reservation.budget <= 0
        ? 0.0
        : (reservation.budgetUsed / reservation.budget)
            .clamp(0.0, 1.0)
            .toDouble();
    final average = reservation.joinedCount == 0
        ? 0
        : (reservation.budgetUsed / reservation.joinedCount).round();
    final status = fraction >= 1
        ? 'OVER BUDGET'
        : fraction >= .85
            ? 'NEAR LIMIT'
            : 'WITHIN BUDGET';
    final statusColor = fraction >= 1
        ? AppColors.danger
        : fraction >= .85
            ? AppColors.warning
            : AppColors.success;

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Corporate Budget',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              StatusPill(
                label: status,
                color: statusColor,
                background: statusColor.withValues(alpha: 0.10),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 9,
              backgroundColor: AppColors.border,
              color: statusColor,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 22,
            runSpacing: 10,
            children: [
              _Amount(label: 'Allocated', value: reservation.budget),
              _Amount(
                  label: 'Used', value: reservation.budgetUsed, color: AppColors.warning),
              _Amount(
                  label: 'Remaining',
                  value: reservation.budgetRemaining,
                  color: AppColors.success),
              _Amount(label: 'Average / Guest', value: average),
              _Amount(
                label: 'Projected Final',
                value: reservation.paymentAmount,
                color: AppColors.purple,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CorporateBillingPanel extends StatelessWidget {
  const _CorporateBillingPanel({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Billing & Payment Terms',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.account_balance_outlined,
                label: 'Billing Method',
                value: reservation.billingMethod,
              ),
              const Divider(),
              _InfoRow(
                icon: Icons.receipt_long_outlined,
                label: 'Invoice',
                value: 'INV-${reservation.id.replaceAll('#', '')} · Draft',
              ),
              const Divider(),
              _InfoRow(
                icon: Icons.event_outlined,
                label: 'Due Date',
                value: '06 Jun 2025',
              ),
              const Divider(),
              _InfoRow(
                icon: Icons.payments_outlined,
                label: 'Amount',
                value: '₹${reservation.paymentAmount}',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _CompactAction(
                    label: 'Generate Invoice',
                    icon: Icons.receipt_long_outlined,
                    onPressed: () => showAppMessage(context, 'Invoice generated.'),
                  ),
                  _CompactAction(
                    label: 'Send Invoice',
                    icon: Icons.send_outlined,
                    onPressed: () => showAppMessage(context, 'Invoice sent.'),
                  ),
                  _CompactAction(
                    label: 'Download',
                    icon: Icons.download_outlined,
                    onPressed: () => showAppMessage(context, 'Invoice downloaded.'),
                  ),
                  _CompactAction(
                    label: 'Print',
                    icon: Icons.print_outlined,
                    onPressed: () => showAppMessage(context, 'Invoice printed.'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (reservation.recurring.isNotEmpty) ...[
          const SizedBox(height: 9),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Recurring Booking',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(reservation.recurring,
                    style: const TextStyle(fontSize: 10, color: AppColors.body)),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    _CompactAction(
                      label: 'Edit Occurrence',
                      icon: Icons.edit_calendar_outlined,
                      onPressed: () => showAppMessage(context, 'Occurrence editor opened.'),
                    ),
                    _CompactAction(
                      label: 'Skip Occurrence',
                      icon: Icons.event_busy_outlined,
                      onPressed: () => showAppMessage(context, 'Occurrence skipped.'),
                    ),
                    _CompactAction(
                      label: 'Cancel Future',
                      icon: Icons.cancel_outlined,
                      onPressed: () => showAppMessage(context, 'Future booking cancellation opened.'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BookingTimeline extends StatelessWidget {
  const _BookingTimeline({required this.status});

  final ReservationStatus status;

  @override
  Widget build(BuildContext context) {
    const labels = <String>[
      'Booking Created',
      'Confirmed',
      'Customer Arrived',
      'Dining',
      'Completed',
    ];
    final activeIndex = switch (status) {
      ReservationStatus.pending => 0,
      ReservationStatus.confirmed => 1,
      ReservationStatus.arrived || ReservationStatus.ordering => 2,
      ReservationStatus.dining => 3,
      ReservationStatus.completed => 4,
      ReservationStatus.cancelled || ReservationStatus.noShow => 0,
    };

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Status Timeline',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              return Wrap(
                spacing: 5,
                runSpacing: 9,
                children: List.generate(labels.length, (index) {
                  final active = index <= activeIndex;
                  return SizedBox(
                    width: constraints.maxWidth < 360
                        ? (constraints.maxWidth - 5) / 2
                        : (constraints.maxWidth - 20) / 5,
                    child: Column(
                      children: [
                        Icon(
                          active
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 19,
                          color: active ? AppColors.success : AppColors.muted,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          labels[index],
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(
                            fontSize: 8,
                            color: AppColors.body,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BookingActions extends StatelessWidget {
  const _BookingActions({
    required this.reservation,
    required this.onStatus,
    required this.onAssignTable,
    required this.onEditBooking,
    required this.onViewFoodOrder,
  });

  final Reservation reservation;
  final Future<void> Function(ReservationStatus) onStatus;
  final VoidCallback onAssignTable;
  final VoidCallback onEditBooking;
  final VoidCallback onViewFoodOrder;

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[
      if (reservation.status == ReservationStatus.pending)
        _CompactAction(
          label: 'Accept',
          icon: Icons.check_rounded,
          filled: true,
          onPressed: () { onStatus(ReservationStatus.confirmed); },
        ),
      if (reservation.type == BookingType.corporate &&
          reservation.status == ReservationStatus.pending)
        _CompactAction(
          label: 'Request Changes',
          icon: Icons.rate_review_outlined,
          onPressed: () =>
              showAppMessage(context, 'Change request sent to the company.'),
        ),
      if (reservation.status == ReservationStatus.pending)
        _CompactAction(
          label: 'Reject',
          icon: Icons.close_rounded,
          onPressed: () { onStatus(ReservationStatus.cancelled); },
        ),
      if (reservation.status == ReservationStatus.pending || reservation.status == ReservationStatus.confirmed)
        _CompactAction(
          label: 'Assign Table',
          icon: Icons.table_restaurant_outlined,
          onPressed: onAssignTable,
        ),
      if (reservation.status == ReservationStatus.confirmed)
        _CompactAction(
          label: 'Mark Arrived',
          icon: Icons.login_rounded,
          filled: true,
          onPressed: () { onStatus(ReservationStatus.arrived); },
        ),
      if (reservation.status == ReservationStatus.arrived ||
          reservation.status == ReservationStatus.ordering)
        _CompactAction(
          label: 'Check In',
          icon: Icons.qr_code_scanner_rounded,
          filled: true,
          onPressed: () { onStatus(ReservationStatus.dining); },
        ),
      if (reservation.preOrderItems.isNotEmpty ||
          reservation.type != BookingType.regular)
        _CompactAction(
          label: 'View Food Order',
          icon: Icons.room_service_outlined,
          onPressed: onViewFoodOrder,
        ),
      if (reservation.status == ReservationStatus.dining ||
          reservation.status == ReservationStatus.ordering ||
          (reservation.type == BookingType.corporate &&
              reservation.status != ReservationStatus.completed &&
              reservation.status != ReservationStatus.cancelled))
        _CompactAction(
          label: 'Complete Booking',
          icon: Icons.task_alt_rounded,
          filled: true,
          onPressed: () { onStatus(ReservationStatus.completed); },
        ),
      if (reservation.status == ReservationStatus.pending || reservation.status == ReservationStatus.confirmed)
        _CompactAction(
          label: 'Edit Booking',
          icon: Icons.edit_outlined,
          onPressed: onEditBooking,
        ),
    ];
    return Wrap(spacing: 7, runSpacing: 7, children: actions);
  }
}

class _CompactAction extends StatelessWidget {
  const _CompactAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    if (filled) {
      return FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 15),
        label: Text(label, style: const TextStyle(fontSize: 9.5)),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          minimumSize: const Size(0, 40),
          visualDensity: VisualDensity.compact,
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 15),
      label: Text(label, style: const TextStyle(fontSize: 9.5)),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary),
        minimumSize: const Size(0, 40),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.body),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 9.5, color: AppColors.body),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 9.5,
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

class _Amount extends StatelessWidget {
  const _Amount({
    required this.label,
    required this.value,
    this.color = AppColors.ink,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 8.5, color: AppColors.body)),
        Text(
          '₹$value',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
