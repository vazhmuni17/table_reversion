import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../models/app_models.dart';
import '../../widgets/ui_components.dart';
import 'reservation_details_screen.dart';
import '../corporate/corporate_bookings_screen.dart';
import '../corporate/corporate_booking_details_screen.dart';

enum _ReservationFilter {
  all,
  active,
  today,
  upcoming,
  pending,
  confirmed,
  completed,
  cancelled,
}

String _publicSix(String value) {
  final clean = value.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
  if (clean.isEmpty) return '—';
  return clean.length <= 6 ? clean : clean.substring(0, 6);
}

class ReservationsScreen extends StatefulWidget {
  const ReservationsScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<ReservationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  BookingType? _selectedType;
  _ReservationFilter _filter = _ReservationFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }


  Future<void> _showQuickFilters(BuildContext context) async {
    final picked = await showModalBottomSheet<_ReservationFilter>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Filter Reservations', style: TextStyle(fontWeight: FontWeight.w800))),
            ..._ReservationFilter.values.map((filter) => ListTile(
              title: Text(filter.name[0].toUpperCase() + filter.name.substring(1)),
              trailing: _filter == filter ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(sheetContext, filter),
            )),
          ],
        ),
      ),
    );
    if (!mounted || picked == null) return;
    setState(() => _filter = picked);
  }

  DateTime? _reservationDate(Reservation reservation) {
    final parsed = DateTime.tryParse(reservation.date);
    if (parsed != null) return DateTime(parsed.year, parsed.month, parsed.day);
    return null;
  }

  bool _matchesFilter(Reservation reservation) {
    final todayNow = DateTime.now();
    final today = DateTime(todayNow.year, todayNow.month, todayNow.day);
    final reservationDate = _reservationDate(reservation);
    final upcoming = reservationDate != null && reservationDate.isAfter(today);
    return switch (_filter) {
      _ReservationFilter.all => true,
      _ReservationFilter.active =>
        reservation.isToday &&
            reservation.status != ReservationStatus.completed &&
            reservation.status != ReservationStatus.cancelled &&
            reservation.status != ReservationStatus.noShow,
      _ReservationFilter.today => reservation.isToday,
      _ReservationFilter.upcoming => upcoming,
      _ReservationFilter.pending => reservation.status == ReservationStatus.pending,
      _ReservationFilter.confirmed => reservation.status == ReservationStatus.confirmed,
      _ReservationFilter.completed => reservation.status == ReservationStatus.completed,
      _ReservationFilter.cancelled =>
        reservation.status == ReservationStatus.cancelled ||
            reservation.status == ReservationStatus.noShow,
    };
  }

  String _dateHeading() {
    if (_filter == _ReservationFilter.active) return 'Active Dine-In Customers';
    if (_filter == _ReservationFilter.upcoming) return 'Upcoming reservations';
    if (_filter == _ReservationFilter.all) return 'All reservations';
    if (_filter == _ReservationFilter.today) {
      final now = DateTime.now();
      const months = <String>['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return 'Today, ${now.day} ${months[now.month - 1]} ${now.year}';
    }
    return '${_filter.name[0].toUpperCase()}${_filter.name.substring(1)} reservations';
  }

  List<Reservation> _visibleReservations(
    RestaurantOperationsProvider provider,
  ) {
    final normalizedQuery = _query.trim().toLowerCase();
    return provider.reservations.where((reservation) {
      final matchesType =
          _selectedType == null || reservation.type == _selectedType;
      final matchesQuery = normalizedQuery.isEmpty ||
          <String>[
            reservation.name,
            reservation.id,
            reservation.table,
            reservation.time,
            reservation.phone,
            reservation.email,
            reservation.event,
            reservation.status.label,
            reservation.arrivalStatus.label,
          ].any((value) => value.toLowerCase().contains(normalizedQuery));
      final matchesFilter = _matchesFilter(reservation);
      return matchesType && matchesQuery && matchesFilter;
    }).toList(growable: false);
  }

  void _openDetails(Reservation reservation) {
    if (reservation.type == BookingType.corporate) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CorporateBookingDetailsScreen(
            bookingId: reservation.id,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReservationDetailsScreen(
          reservationId: reservation.id,
          onRootSelected: widget.onRootSelected,
        ),
      ),
    );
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
    final reservations = _visibleReservations(provider);
    final filterScope = provider.reservations.where(_matchesFilter).toList(growable: false);

    return PageFrame(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(
            title: 'Reservations',
            subtitle: 'Regular, group and corporate dine-in bookings',
            actions: [
              IconButton(
                tooltip: 'Corporate Bookings & Quotations',
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CorporateBookingsScreen())),
                icon: const Icon(Icons.business_center_rounded, size: 21, color: AppColors.primary),
              ),
              IconButton(tooltip: 'Refresh', onPressed: () => context.read<RestaurantOperationsProvider>().load(), icon: const Icon(Icons.refresh_rounded, size: 21)),
              IconButton(tooltip: 'Search', onPressed: () => _searchFocusNode.requestFocus(), icon: const Icon(Icons.search_rounded, size: 21)),
              IconButton(tooltip: 'Filter', onPressed: () => _showQuickFilters(context), icon: const Icon(Icons.tune_rounded, size: 21)),
            ],
          ),
          const EmptySpace(14),
          TextField(
            focusNode: _searchFocusNode,
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Search customer name, booking #, table, time or status',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.peachSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.business_center_outlined, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Corporate Booking Requests & Quotations',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CorporateBookingsScreen())),
                  child: const Text(
                    'Manage →',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const EmptySpace(10),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 4,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final type = index == 0 ? null : BookingType.values[index - 1];
                final count = type == null
                    ? provider.reservations.length
                    : provider.reservations.where((reservation) => reservation.type == type).length;
                final selected = _selectedType == type;
                return ChoiceChip(
                  selected: selected,
                  showCheckmark: false,
                  onSelected: (_) {
                    setState(() {
                      _selectedType = type;
                      if (type != null) {
                        final inFilter = provider.reservations.where((r) => r.type == type && _matchesFilter(r)).length;
                        if (inFilter == 0 && provider.reservations.any((r) => r.type == type)) {
                          _filter = _ReservationFilter.all;
                        }
                      }
                    });
                  },
                  selectedColor: AppColors.peach,
                  side: BorderSide(
                    color: selected ? AppColors.primary : AppColors.border,
                  ),
                  label: Text(
                    '${type?.label ?? 'All'} ($count)',
                    style: const TextStyle(fontSize: 9.5),
                  ),
                );
              },
            ),
          ),
          const EmptySpace(10),
          _ReservationMetrics(reservations: provider.reservations),
          const EmptySpace(10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_ReservationFilter.values.length, (index) {
                const labels = <String>[
                  'All',
                  'Active Customers ⚡',
                  'Today',
                  'Upcoming',
                  'Pending',
                  'Confirmed',
                  'Completed',
                  'Cancelled',
                ];
                final filter = _ReservationFilter.values[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    selected: _filter == filter,
                    showCheckmark: false,
                    label: Text(labels[index], style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700)),
                    selectedColor: AppColors.peachSoft,
                    side: BorderSide(
                      color: _filter == filter
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
                );
              }),
            ),
          ),
          const EmptySpace(10),
          if (_filter == _ReservationFilter.active) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.warning),
              ),
              child: const Row(
                children: [
                  Icon(Icons.flash_on_rounded, color: Color(0xFFE8A000), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'DINE-IN — ACTIVE CUSTOMERS\nMark physical customer arrival & track live dining sessions',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF422006)),
                    ),
                  ),
                ],
              ),
            ),
            const EmptySpace(10),
          ],
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 15, color: AppColors.body),
              const SizedBox(width: 7),
              Text(
                _dateHeading(),
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                '${reservations.length} result${reservations.length == 1 ? '' : 's'}',
                style: const TextStyle(fontSize: 9, color: AppColors.body),
              ),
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
          else if (reservations.isEmpty)
            const SurfaceCard(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No reservations match these filters.'),
                ),
              ),
            )
          else
            ...reservations.map(
              (reservation) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SurfaceCard(
                  padding: EdgeInsets.zero,
                  child: _ActiveCustomerListCard(
                    reservation: reservation,
                    onTap: () => _openDetails(reservation),
                    onMarkArrived: () async {
                      final ok = await provider.toggleCustomerArrival(reservation.id);
                      if (!context.mounted) return;
                      showAppMessage(context, ok
                          ? (reservation.arrivalStatus == ArrivalStatus.arrived
                              ? 'Arrival reset for ${reservation.name}.'
                              : 'Marked ${reservation.name} as ARRIVED! Customer can now check in.')
                          : 'Unable to update customer arrival.');
                    },
                    onComplete: (reservation.status == ReservationStatus.completed || reservation.status == ReservationStatus.cancelled)
                        ? null
                        : () async {
                            final err = await provider.setReservationStatus(reservation.id, ReservationStatus.completed);
                            if (!context.mounted) return;
                            showAppMessage(context, err ?? 'Marked ${reservation.name} as Completed!');
                          },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReservationMetrics extends StatelessWidget {
  const _ReservationMetrics({required this.reservations});

  final List<Reservation> reservations;

  @override
  Widget build(BuildContext context) {
    final metrics = <({String label, int value, IconData icon, Color color})>[
      (
        label: 'Total',
        value: reservations.length,
        icon: Icons.event_note_outlined,
        color: AppColors.primary,
      ),
      (
        label: 'Regular',
        value: reservations.where((r) => r.type == BookingType.regular).length,
        icon: BookingType.regular.icon,
        color: BookingType.regular.color,
      ),
      (
        label: 'Group',
        value: reservations.where((r) => r.type == BookingType.group).length,
        icon: BookingType.group.icon,
        color: BookingType.group.color,
      ),
      (
        label: 'Corporate',
        value: reservations.where((r) => r.type == BookingType.corporate).length,
        icon: BookingType.corporate.icon,
        color: BookingType.corporate.color,
      ),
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

class _ActiveCustomerListCard extends StatelessWidget {
  const _ActiveCustomerListCard({
    required this.reservation,
    required this.onTap,
    required this.onMarkArrived,
    this.onComplete,
  });

  final Reservation reservation;
  final VoidCallback onTap;
  final Future<void> Function() onMarkArrived;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isArrived = reservation.arrivalStatus == ArrivalStatus.arrived;
    final isCheckedIn = reservation.status == ReservationStatus.arrived ||
        reservation.status == ReservationStatus.dining ||
        reservation.status == ReservationStatus.ordering;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Customer Name, Table, Arrival Toggle / Badge
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: isArrived
                      ? const Color(0xFFE8F5E9)
                      : (dark ? const Color(0xFF2C2F36) : const Color(0xFFF3F3F8)),
                  child: Icon(
                    isArrived ? Icons.check_circle_rounded : Icons.person_outline_rounded,
                    color: isArrived ? const Color(0xFF2E7D32) : AppColors.body,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            reservation.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.peachSoft,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              reservation.table,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Booking ${_publicSix(reservation.id)} • ${reservation.time} • ${reservation.guests} Guests',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.body),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),

                // Arrival Toggle Indicator - persisted through backend
                InkWell(
                  onTap: onMarkArrived,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isArrived
                        ? const Color(0xFFE8F5E9)
                        : (dark ? const Color(0xFF2A2D35) : const Color(0xFFEEEEEE)),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isArrived ? const Color(0xFF2E7D32) : Colors.grey.shade400,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isArrived ? const Color(0xFF2E7D32) : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isArrived ? 'ARRIVED (ON)' : 'OFF',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: isArrived ? const Color(0xFF2E7D32) : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),

            // Middle Action Row depending on status
            if (isArrived && !isCheckedIn) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFA5D6A7)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_outline_rounded, size: 16, color: Color(0xFF2E7D32)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'CUSTOMER ARRIVED ✓\n"Customer can now Check In from their DiniBee app."\nStatus: Waiting for customer Check-In...',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF1B5E20)),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (isCheckedIn) ...[
              // Active Dining Live Timer & Bill Details Card
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F9F4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFC8E6C9)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.timer_outlined, color: Color(0xFF2E7D32), size: 18),
                        const SizedBox(width: 6),
                        const Text(
                          'Checked In:',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          reservation.time,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF1B5E20)),
                        ),
                        const Spacer(),
                        const Icon(Icons.hourglass_bottom_rounded, size: 15, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          'Duration: ${reservation.formattedDuration}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Food Orders: ${reservation.ordersSubmitted}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Current Bill: ₹${reservation.finalPayableAmount}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF2E7D32)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onTap,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('VIEW ORDERS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onTap,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('VIEW BILL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.peach,
                        foregroundColor: AppColors.primary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('DETAILS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
