import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../core/app_notification_service.dart';
import '../data/models.dart';
import '../data/repositories/menu_repository.dart';
import '../data/repositories/discovery_repository.dart';
import '../data/repositories/availability_repository.dart';
import '../data/repositories/reservation_repository.dart';
import '../data/repositories/membership_repository.dart';
import '../data/repositories/payment_repository.dart';
import '../core/payment/razorpay_checkout.dart';
import '../widgets/backend_image.dart';
import '../features/loyalty/provider/loyalty_provider.dart';
import '../widgets/common_widgets.dart';

class BookingDateTimeScreen extends StatefulWidget {
  const BookingDateTimeScreen({super.key});

  @override
  State<BookingDateTimeScreen> createState() => _BookingDateTimeScreenState();
}

class _BookingDateTimeScreenState extends State<BookingDateTimeScreen> {
  int _selectedDate = 0;
  String _selectedTime = '';
  int _guests = 2;
  final AvailabilityRepository _availability = AvailabilityRepository();
  late List<DateTime> _dates;
  List<String> _times = <String>[];
  List<AvailabilitySlot> _slots = <AvailabilitySlot>[];
  List<AvailableTableInfo> _availableTables = <AvailableTableInfo>[];
  bool _loadingTimes = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _dates = List<DateTime>.generate(7, (i) => today.add(Duration(days: i)));
    _restoreRestaurantAndLoad();
  }

  Future<void> _restoreRestaurantAndLoad() async {
    if (BookingDraftState.instance.restaurant == null) {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('bookeat_booking_restaurant_id') ?? '';
      if (id.isNotEmpty) {
        final restaurant = await DiscoveryRepository().getRestaurant(id);
        if (restaurant != null) BookingDraftState.instance.restaurant = restaurant;
      }
    }
    if (mounted) setState(() {});
    await _loadAvailability();
  }

  Future<void> _loadAvailability() async {
    final restaurantId = BookingDraftState.instance.restaurant?.id ?? '';
    if (restaurantId.isEmpty) return;
    setState(() => _loadingTimes = true);
    try {
      final data = await _availability.getAvailabilityDetails(
        restaurantId: restaurantId,
        date: _dates[_selectedDate],
        guests: _guests,
      );
      if (!mounted) return;
      setState(() {
        _slots = data.timeSlots;
        _availableTables = data.tables;
        _times = data.timeSlots.map((s) => s.displayTime).toList();
        _selectedTime = _times.isEmpty ? '' : _times.first;
      });
    } catch (_) {
      if (mounted) setState(() { _times = <String>[]; _selectedTime = ''; _slots = []; _availableTables = []; });
    } finally {
      if (mounted) setState(() => _loadingTimes = false);
    }
  }


  Future<void> _openCalendar() async {
    final now = DateTime.now();
    final restaurantId = BookingDraftState.instance.restaurant?.id ?? '';
    final picked = await showDatePicker(
      context: context,
      initialDate: _dates[_selectedDate],
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1, now.month, now.day),
      helpText: 'Select booking date',
    );
    if (picked == null || !mounted) return;
    final day = DateTime(picked.year, picked.month, picked.day);
    setState(() {
      _dates = List<DateTime>.generate(7, (i) => day.add(Duration(days: i)));
      _selectedDate = 0;
      _selectedTime = '';
      _times = [];
      _slots = [];
      _availableTables = [];
    });
    if (restaurantId.isNotEmpty) await _loadAvailability();
  }

  String _dayLabel(DateTime d, int index) {
    if (index == 0) return 'Today';
    const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    return days[d.weekday - 1];
  }
  String _month(DateTime d) => const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][d.month - 1];
  String _dateText(DateTime d) => '${d.day} ${_month(d)} ${d.year}';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book a Table')),
      body: ResponsiveBody(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 18),
          children: <Widget>[
            const BookingProgress(activeStep: 0),
            const RestaurantBookingHeader(showBookingMeta: false),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: Text('Select Date', style: Theme.of(context).textTheme.titleMedium)),
              IconButton(
                tooltip: 'Open calendar',
                icon: const Icon(Icons.calendar_month_rounded, color: AppColors.goldDeep),
                onPressed: _openCalendar,
              ),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _dates.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final date = _dates[index];
                  final selected = index == _selectedDate;
                  final dark = Theme.of(context).brightness == Brightness.dark;

                  return InkWell(
                    onTap: () { setState(() => _selectedDate = index); _loadAvailability(); },
                    borderRadius: BorderRadius.circular(38),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 72,
                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                      decoration: BoxDecoration(
                        color: selected
                            ? (dark
                                ? AppColors.gold.withValues(alpha: 0.15)
                                : const Color(0xFFFFFBF0))
                            : (dark
                                ? const Color(0xFF22242A)
                                : const Color(0xFFF3F3F8)),
                        borderRadius: BorderRadius.circular(38),
                        border: Border.all(
                          color: selected ? AppColors.gold : Colors.transparent,
                          width: 2.0,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              _dayLabel(date, index),
                              style: TextStyle(
                                color: selected
                                    ? AppColors.goldDeep
                                    : (dark
                                        ? Colors.white70
                                        : const Color(0xFF6E7178)),
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected
                                  ? AppColors.gold
                                  : (dark
                                      ? const Color(0xFF2F323A)
                                      : Colors.white),
                              boxShadow: <BoxShadow>[
                                if (!selected)
                                  BoxShadow(
                                    color: Colors.black
                                        .withValues(alpha: dark ? 0.2 : 0.06),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text(
                                  '${date.day}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    height: 1.1,
                                    color: selected
                                        ? Colors.white
                                        : (dark
                                            ? Colors.white
                                            : const Color(0xFF2D3139)),
                                  ),
                                ),
                                Text(
                                  _month(date),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    height: 1.1,
                                    color: selected
                                        ? Colors.white.withValues(alpha: 0.9)
                                        : (dark
                                            ? Colors.white60
                                            : const Color(0xFF70737B)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 21),
            Text('Select Time', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _times.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 8,
                mainAxisSpacing: 9,
                childAspectRatio: 2.05,
              ),
              itemBuilder: (context, index) {
                final time = _times[index];
                final selected = time == _selectedTime;
                return InkWell(
                  onTap: () => setState(() => _selectedTime = time),
                  borderRadius: BorderRadius.circular(9),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.gold.withValues(alpha: 0.12)
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: selected
                            ? AppColors.gold
                            : Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      time,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                const Icon(Icons.schedule, color: AppColors.goldDeep, size: 18),
                const SizedBox(width: 7),
                Text('Your table will be held for 15 minutes.',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 20),
            Text('Number of Guests',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            SurfaceCard(
              child: Row(
                children: <Widget>[
                  IconButton.outlined(
                    onPressed: _guests > 1
                        ? () {
                            setState(() => _guests--);
                            BookingDraftState.instance.updateGuests(_guests);
                            _loadAvailability();
                          }
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        Text('$_guests Guests',
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        Text('(Max 10 guests per table)',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: _guests < 10
                        ? () {
                            setState(() => _guests++);
                            BookingDraftState.instance.updateGuests(_guests);
                            _loadAvailability();
                          }
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BookingFooter(
        label: 'NEXT',
        onPressed: () {
          if (_selectedTime.isEmpty) {
            showBookEatMessage(context, _loadingTimes ? 'Loading live availability...' : 'No available time slots for this date.');
            return;
          }
          final date = _dates[_selectedDate];
          final matchingSlot = _slots.firstWhere(
            (s) => s.displayTime == _selectedTime,
            orElse: () => _slots.isNotEmpty ? _slots.first : AvailabilitySlot(startsAt: '', displayTime: _selectedTime),
          );
          final firstTable = _availableTables.isNotEmpty ? _availableTables.first : null;
          BookingDraftState.instance.updateDateTime(
            _dateText(date),
            _selectedTime,
            startsAtIso: matchingSlot.startsAt.isNotEmpty ? matchingSlot.startsAt : null,
            dateTime: date,
          );
          if (firstTable != null) {
            BookingDraftState.instance.selectedTableId = firstTable.id;
          }
          Navigator.pushNamed(context, AppRoutes.bookingGuests);
        },
      ),
    );
  }
}

class BookingGuestsScreen extends StatefulWidget {
  const BookingGuestsScreen({super.key});

  @override
  State<BookingGuestsScreen> createState() => _BookingGuestsScreenState();
}

class _BookingGuestsScreenState extends State<BookingGuestsScreen> {
  int _guests = 2;
  int _requestLength = 0;
  final MembershipRepository _membershipRepository = MembershipRepository();
  bool _membershipLoading = true;
  bool _isVipMember = false;

  @override
  void initState() {
    super.initState();
    _guests = BookingDraftState.instance.guests;
    _loadMembership();
  }

  Future<void> _loadMembership() async {
    try {
      final status = await _membershipRepository.current();
      if (!mounted) return;
      setState(() { _isVipMember = status.active; _membershipLoading = false; });
      BookingDraftState.instance.toggleMembership(status.active);
      if (!status.active) BookingDraftState.instance.clearPreOrder();
    } catch (_) {
      if (!mounted) return;
      setState(() { _isVipMember = false; _membershipLoading = false; });
      BookingDraftState.instance.toggleMembership(false);
      BookingDraftState.instance.clearPreOrder();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Book a Table')),
      body: ResponsiveBody(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 20),
          children: <Widget>[
            const BookingProgress(activeStep: 1),
            const RestaurantBookingHeader(),
            const SizedBox(height: 24),
            Text('Number of Guests',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Select the number of guests for your reservation.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              child: Row(
                children: <Widget>[
                  IconButton.outlined(
                    onPressed: _guests > 1
                        ? () {
                            setState(() => _guests--);
                            BookingDraftState.instance.updateGuests(_guests);
                          }
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            const Icon(Icons.groups_2_outlined,
                                color: AppColors.goldDeep, size: 29),
                            const SizedBox(width: 9),
                            Text('$_guests',
                                style: const TextStyle(
                                    fontSize: 28, fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const Text('Guests'),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: _guests < 10
                        ? () {
                            setState(() => _guests++);
                            BookingDraftState.instance.updateGuests(_guests);
                          }
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text('Max 10 guests per table',
                  style: Theme.of(context).textTheme.bodySmall),
            ),
            const SizedBox(height: 30),
            Text.rich(
              const TextSpan(
                text: 'Special Request ',
                children: <InlineSpan>[
                  TextSpan(
                    text: '(Optional)',
                    style: TextStyle(fontWeight: FontWeight.w400),
                  ),
                ],
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Let us know if you have any special request.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              maxLines: 5,
              maxLength: 120,
              onChanged: (value) {
                setState(() => _requestLength = value.length);
                BookingDraftState.instance.specialRequest =
                    value.isEmpty ? 'Near to window, please.' : value;
              },
              decoration: InputDecoration(
                hintText:
                    'E.g. Birthday celebration, anniversary, window seat, high chair for baby, etc.',
                counterText: '$_requestLength/120',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 18),
            SurfaceCard(
              color: _isVipMember
                  ? AppColors.gold.withValues(alpha: 0.12)
                  : (dark ? const Color(0xFF1E2125) : const Color(0xFFF4F4F6)),
              child: Row(
                children: <Widget>[
                  Icon(_isVipMember ? Icons.workspace_premium_rounded : Icons.card_membership_outlined,
                      color: _isVipMember ? AppColors.goldDeep : Colors.grey, size: 24),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                    Text(_membershipLoading ? 'Checking membership...' : (_isVipMember ? 'DiniBee VIP Member' : 'Standard User (Non-Member)'),
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _isVipMember ? AppColors.goldDeep : null)),
                    const SizedBox(height: 2),
                    Text(_isVipMember ? 'Food pre-ordering unlocked for your booking.' : 'Explore restaurant menus before dining in.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                  ])),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SurfaceCard(
              color: AppColors.gold.withValues(alpha: 0.08),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.info_outline_rounded,
                      color: AppColors.goldDeep),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      'Some tables may not be available for the selected number of guests and time.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BookingFooter(
        label: 'NEXT',
        onPressed: () async {
          if (_membershipLoading) await _loadMembership();
          if (!context.mounted) return;
          Navigator.pushNamed(context, AppRoutes.preOrder);
        },
      ),
    );
  }
}

class ChooseTableScreen extends StatefulWidget {
  const ChooseTableScreen({super.key});

  @override
  State<ChooseTableScreen> createState() => _ChooseTableScreenState();
}

class _ChooseTableScreenState extends State<ChooseTableScreen> {
  int _selectedTable = 0;
  String _selectedFloor = 'Ground Floor';

  final Set<int> _reservedTables = <int>{};
  final Set<int> _waitlistedTables = <int>{};
  final AvailabilityRepository _availabilityRepository = AvailabilityRepository();
  List<AvailableTableInfo> _liveTables = <AvailableTableInfo>[];
  bool _loadingLiveTables = true;
  String? _liveTableError;

  @override
  void initState() {
    super.initState();
    _selectedTable = BookingDraftState.instance.selectedTable;
    _selectedFloor = BookingDraftState.instance.selectedFloor;
    _loadLiveTables();
  }

  String? _selectedSlotTime() {
    final iso = BookingDraftState.instance.selectedStartsAtIso;
    final parsed = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (parsed != null) {
      return '${parsed.hour.toString().padLeft(2, '0')}:${parsed.minute.toString().padLeft(2, '0')}';
    }
    final raw = BookingDraftState.instance.selectedTime.trim();
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false).firstMatch(raw);
    if (match == null) return null;
    var hour = int.tryParse(match.group(1) ?? '') ?? 0;
    final minute = int.tryParse(match.group(2) ?? '') ?? 0;
    final suffix = (match.group(3) ?? '').toUpperCase();
    if (suffix == 'PM' && hour != 12) hour += 12;
    if (suffix == 'AM' && hour == 12) hour = 0;
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  Future<void> _loadLiveTables() async {
    final draft = BookingDraftState.instance;
    final restaurantId = draft.restaurant?.id ?? '';
    final date = draft.selectedDateDateTime ?? DateTime.now();
    if (restaurantId.isEmpty) {
      if (mounted) setState(() { _loadingLiveTables = false; _liveTableError = 'Restaurant is not selected.'; });
      return;
    }
    if (mounted) setState(() { _loadingLiveTables = true; _liveTableError = null; });
    try {
      final data = await _availabilityRepository.getAvailabilityDetails(
        restaurantId: restaurantId,
        date: date,
        guests: draft.guests,
        time: _selectedSlotTime(),
      );
      if (!mounted) return;
      final tables = List<AvailableTableInfo>.from(data.tables)
        ..sort((a, b) {
          final c = a.capacity.compareTo(b.capacity);
          return c != 0 ? c : a.tableNumber.compareTo(b.tableNumber);
        });
      setState(() {
        _liveTables = tables;
        _loadingLiveTables = false;
        _liveTableError = tables.isEmpty ? 'No active bookable tables fit this guest count and time.' : null;
      });
      final selectedId = draft.selectedTableId;
      if (selectedId != null && selectedId.isNotEmpty && !tables.any((t) => t.id == selectedId)) {
        draft.selectedTableId = null;
        setState(() => _selectedTable = 0);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() { _loadingLiveTables = false; _liveTableError = 'Unable to load live tables. Please retry.'; });
    }
  }

  String _floorLabel(int floor) => floor <= 1 ? 'Ground Floor' : 'Floor $floor';

  int _displayTableNumber(AvailableTableInfo table, int fallback) {
    final digits = RegExp(r'\d+').firstMatch(table.tableNumber)?.group(0);
    return int.tryParse(digits ?? '') ?? fallback;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = _selectedTable > 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(isSelected ? 'Table Selected' : 'Select Table'),
        centerTitle: true,
      ),
      body: ResponsiveBody(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            const SizedBox(height: 8),
            // Restaurant Summary Card
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1E2127) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFF0F0F5),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.2 : 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: BackendImage(BookingDraftState.instance.restaurant?.image, width: 64, height: 64, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          BookingDraftState.instance.restaurant?.name ?? 'Restaurant',
                          style: TextStyle(
                            fontFamily: 'BookEatSans',
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: dark ? Colors.white : const Color(0xFF10131A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${BookingDraftState.instance.restaurant?.cuisine ?? ''} • ${BookingDraftState.instance.restaurant?.diningStyle ?? ''}',
                          style: TextStyle(
                            fontFamily: 'BookEatSans',
                            fontSize: 12,
                            color: dark ? Colors.white60 : const Color(0xFF6B6E74),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: <Widget>[
                            const Icon(Icons.calendar_today_rounded,
                                size: 12, color: AppColors.goldDeep),
                            const SizedBox(width: 4),
                            Text(
                              BookingDraftState.instance.selectedDate,
                              style: TextStyle(
                                fontFamily: 'BookEatSans',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: dark ? Colors.white70 : const Color(0xFF33353A),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.access_time_rounded,
                                size: 12, color: AppColors.goldDeep),
                            const SizedBox(width: 4),
                            Text(
                              BookingDraftState.instance.selectedTime,
                              style: TextStyle(
                                fontFamily: 'BookEatSans',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: dark ? Colors.white70 : const Color(0xFF33353A),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: <Widget>[
                            const Icon(Icons.people_outline_rounded,
                                size: 13, color: AppColors.goldDeep),
                            const SizedBox(width: 4),
                            Text(
                              BookingDraftState.instance.guestsText,
                              style: TextStyle(
                                fontFamily: 'BookEatSans',
                                fontSize: 11,
                                color: dark ? Colors.white60 : const Color(0xFF5A5C60),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Icon(Icons.chair_outlined,
                                size: 13, color: AppColors.goldDeep),
                            const SizedBox(width: 4),
                            Text(
                              BookingDraftState.instance.seatingType,
                              style: TextStyle(
                                fontFamily: 'BookEatSans',
                                fontSize: 11,
                                color: dark ? Colors.white60 : const Color(0xFF5A5C60),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Live backend tables grouped by their real seating capacity.
            // 2-seater and 4-seater tables are kept as separate groups.
            Row(
              children: [
                Text(
                  'Select Table',
                  style: TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: dark ? Colors.white : const Color(0xFF10131A),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Refresh live tables',
                  onPressed: _loadingLiveTables ? null : _loadLiveTables,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_loadingLiveTables)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 44),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_liveTableError != null)
              SurfaceCard(
                child: Column(
                  children: [
                    const Icon(Icons.event_seat_outlined, color: AppColors.goldDeep, size: 30),
                    const SizedBox(height: 8),
                    Text(_liveTableError!, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _loadLiveTables,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else
              ..._buildCapacityGroups(dark),
            const SizedBox(height: 16),

            // Selected Table Summary Card (Screen B)
            if (isSelected)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2127) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.4),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: <Widget>[
                    // Gold Table Number Badge
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.gold,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x33E8A000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$_selectedTable',
                        style: const TextStyle(
                          fontFamily: 'BookEatSans',
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1E1500),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Table $_selectedTable',
                            style: TextStyle(
                              fontFamily: 'BookEatSans',
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: dark ? Colors.white : const Color(0xFF10131A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$_selectedFloor  •  Indoor',
                            style: TextStyle(
                              fontFamily: 'BookEatSans',
                              fontSize: 12,
                              color: dark ? Colors.white60 : const Color(0xFF6B6E74),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _selectedLiveTable == null
                                ? 'Live table selected'
                                : 'Capacity: ${_selectedLiveTable!.capacity} Guests (${_selectedLiveTable!.capacity} Seats)',
                            style: TextStyle(
                              fontFamily: 'BookEatSans',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: dark ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF4A4D54),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),

            // Primary Gold Action Button & Subtitle
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: !isSelected || BookingDraftState.instance.selectedTableId == null ? null : () async {
                  BookingDraftState.instance.selectedTable = _selectedTable;
                  var isMember = false;
                  try { isMember = (await MembershipRepository().current()).active; } catch (_) { isMember = false; }
                  BookingDraftState.instance.toggleMembership(isMember);
                  if (!isMember) BookingDraftState.instance.clearPreOrder();
                  if (!context.mounted) return;
                  Navigator.pushNamed(context, AppRoutes.preOrder);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: const Color(0xFF1E1500),
                  elevation: 3,
                  shadowColor: AppColors.gold.withValues(alpha: 0.35),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'BookEatSans',
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: 0.8,
                  ),
                ),
                child: Text(isSelected ? 'CONFIRM & CONTINUE' : 'RESERVE TABLE'),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                'You won’t be charged yet',
                style: TextStyle(
                  fontFamily: 'BookEatSans',
                  fontSize: 12,
                  color: dark ? Colors.white60 : const Color(0xFF6B6E74),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 2, // Bookings highlighted
        selectedItemColor: AppColors.goldDeep,
        unselectedItemColor: dark ? Colors.white38 : Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 0) {
            Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
          } else if (index == 1) {
            Navigator.pushNamed(context, AppRoutes.restaurants);
          } else if (index == 2) {
            Navigator.pushNamed(context, AppRoutes.myBookings);
          } else if (index == 3) {
            Navigator.pushNamed(context, AppRoutes.profile);
          }
        },
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            activeIcon: Icon(Icons.search),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            activeIcon: Icon(Icons.calendar_today),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  void _showWaitlistBottomSheet(int tableNumber) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isWaitlisted = _waitlistedTables.contains(tableNumber);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: dark ? const Color(0xFF1E2127) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFECB3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.access_time_filled_rounded,
                    color: AppColors.goldDeep,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Table #$tableNumber is Reserved',
                        style: TextStyle(
                          fontFamily: 'BookEatSans',
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: dark ? Colors.white : const Color(0xFF10131A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isWaitlisted
                            ? 'You are #1 on the Waiting List'
                            : 'Current reservation active',
                        style: TextStyle(
                          fontFamily: 'BookEatSans',
                          fontSize: 12.5,
                          color: dark ? Colors.white70 : const Color(0xFF6B6E74),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Informational Auto-Booking Card
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF282C34) : const Color(0xFFFFFBEA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.autorenew_rounded,
                      size: 22, color: AppColors.goldDeep),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Automatic Booking: When current reservation is cancelled or finished, Table #$tableNumber will automatically book for you.',
                      style: TextStyle(
                        fontFamily: 'BookEatSans',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: dark ? Colors.white70 : const Color(0xFF4A4D54),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (!isWaitlisted) ...[
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _waitlistedTables.add(tableNumber);
                    });
                    _showWaitlistConfirmation(tableNumber);
                  },
                  icon: const Icon(Icons.hourglass_top_rounded, size: 18),
                  label: Text('JOIN WAITLIST FOR TABLE #$tableNumber'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: const Color(0xFF1E1500),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'BookEatSans',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _simulateAutoBookTable(tableNumber);
                  },
                  icon: const Icon(Icons.check_circle_rounded, size: 18),
                  label: const Text('SIMULATE CANCEL / FINISH RESERVATION'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'BookEatSans',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _waitlistedTables.remove(tableNumber);
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Removed from Table #$tableNumber waitlist.'),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Leave Waitlist'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showWaitlistConfirmation(int tableNumber) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Joined Waitlist for Table #$tableNumber! ⏳'),
        content: Text(
          'You are now registered on the waiting list for Table #$tableNumber.\n\nAs soon as the current reservation is cancelled or finished, Table #$tableNumber will be automatically booked for you.',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: const Color(0xFF1E1500),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('GOT IT'),
          ),
        ],
      ),
    );
  }

  void _simulateAutoBookTable(int tableNumber) {
    setState(() {
      _reservedTables.remove(tableNumber);
      _waitlistedTables.remove(tableNumber);
      _selectedTable = tableNumber;
    });

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Table #$tableNumber Automatically Booked! 🎉'),
        content: Text(
          'The previous reservation for Table #$tableNumber was completed / cancelled.\n\nTable #$tableNumber has now been AUTOMATICALLY BOOKED for you!',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CONTINUE BOOKING'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCapacityGroups(bool dark) {
    final grouped = <int, List<AvailableTableInfo>>{};
    for (final table in _liveTables) {
      if (table.capacity <= 0) continue;
      grouped.putIfAbsent(table.capacity, () => <AvailableTableInfo>[]).add(table);
    }
    final capacities = grouped.keys.toList()..sort();
    final widgets = <Widget>[];
    for (final capacity in capacities) {
      final tables = grouped[capacity]!;
      widgets.add(Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 10),
        child: Row(children: [
          Icon(Icons.table_restaurant_outlined, size: 18, color: dark ? AppColors.gold : AppColors.goldDeep),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              '$capacity Seater Tables',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 8),
          Text('${tables.length} available', style: Theme.of(context).textTheme.bodySmall),
        ]),
      ));
      widgets.add(GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: tables.length,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 190,
          mainAxisExtent: 126,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemBuilder: (context, index) => _buildLiveTableCard(tables[index], index + 1),
      ));
      widgets.add(const SizedBox(height: 12));
    }
    return widgets;
  }

  Widget _buildLiveTableCard(AvailableTableInfo table, int fallbackNumber) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final draft = BookingDraftState.instance;
    final selected = draft.selectedTableId == table.id;
    final tableNumber = _displayTableNumber(table, fallbackNumber);
    final bg = selected ? AppColors.gold.withValues(alpha: .18) : (dark ? const Color(0xFF1E2127) : Colors.white);
    final border = selected ? AppColors.goldDeep : (dark ? Colors.white12 : const Color(0xFFE1E3E8));
    return InkWell(
      onTap: () {
        final floor = _floorLabel(table.floor);
        setState(() { _selectedTable = tableNumber; _selectedFloor = floor; });
        draft.updateTable(
          tableNumber,
          floor: floor,
          seating: table.section.isEmpty ? 'Indoor' : table.section,
          tableId: table.id,
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border, width: selected ? 1.8 : 1),
        ),
        child: Column(children: [
          Expanded(child: _tableCapacityVisual(table.capacity, selected, dark)),
          const SizedBox(height: 6),
          Text(table.tableNumber.isEmpty ? 'Table $tableNumber' : 'Table ${table.tableNumber}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('${table.capacity} seats • ${table.section.isEmpty ? _floorLabel(table.floor) : table.section}', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10.5)),
        ]),
      ),
    );
  }

  Widget _tableCapacityVisual(int capacity, bool selected, bool dark) {
    final line = selected ? AppColors.goldDeep : (dark ? Colors.white54 : const Color(0xFF8A8D94));
    final tableColor = selected ? AppColors.gold : (dark ? const Color(0xFF2C2F36) : const Color(0xFFF5F5F8));
    final chairCount = capacity <= 2 ? 2 : (capacity <= 4 ? 4 : (capacity <= 6 ? 6 : 8));
    final chairs = <Widget>[];
    final positions = <Offset>[
      const Offset(34, 1), const Offset(34, 53), const Offset(1, 27), const Offset(67, 27),
      const Offset(12, 5), const Offset(56, 5), const Offset(12, 49), const Offset(56, 49),
    ];
    for (var i = 0; i < chairCount; i++) {
      final pos = positions[i];
      chairs.add(Positioned(
        left: pos.dx, top: pos.dy,
        child: Container(width: 10, height: 10, decoration: BoxDecoration(color: dark ? const Color(0xFF20232A) : Colors.white, borderRadius: BorderRadius.circular(3), border: Border.all(color: line, width: 1))),
      ));
    }
    return SizedBox(
      width: 78, height: 64,
      child: Stack(clipBehavior: Clip.none, children: [
        ...chairs,
        Positioned(left: 20, top: 16, child: Container(
          width: 46, height: 36, alignment: Alignment.center,
          decoration: BoxDecoration(color: tableColor, borderRadius: BorderRadius.circular(capacity <= 4 ? 18 : 8), border: Border.all(color: line, width: 1.2)),
          child: Text('$capacity', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: selected ? const Color(0xFF1E1500) : line)),
        )),
      ]),
    );
  }

  AvailableTableInfo? get _selectedLiveTable {
    final id = BookingDraftState.instance.selectedTableId;
    if (id == null || id.isEmpty) return null;
    for (final table in _liveTables) {
      if (table.id == id) return table;
    }
    return null;
  }

  String _getTableCapacityText(int number) {
    switch (number) {
      case 1:
      case 2:
      case 10:
        return 'Capacity: 1 - 2 Guests (2 Seats)';
      case 9:
        return 'Capacity: 4 - 6 Guests (6 Seats)';
      default:
        return 'Capacity: 2 - 4 Guests (4 Seats)';
    }
  }

  Widget _buildTableCard(int number, {bool isRectangle = false}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selected = _selectedTable == number;
    final reserved = _reservedTables.contains(number);
    final isWaitlisted = _waitlistedTables.contains(number);
    final isTwoSeater = (number == 1 || number == 2 || number == 10);

    final tableBg = selected
        ? AppColors.gold
        : reserved
            ? const Color(0xFF5A5C64)
            : (dark ? const Color(0xFF2C2F36) : const Color(0xFFF7F7FA));

    final tableBorder = selected
        ? const Color(0xFFD89000)
        : reserved
            ? const Color(0xFF4A4C54)
            : (dark ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFDCDCE4));

    final chairBorder = selected
        ? const Color(0xFFD89000)
        : reserved
            ? const Color(0xFF5A5C64)
            : (dark ? Colors.white24 : const Color(0xFFD5D5DF));
    final textColor = selected
        ? const Color(0xFF1E1500)
        : reserved
            ? Colors.white
            : (dark ? Colors.white : const Color(0xFF10131A));

    return GestureDetector(
      onTap: () {
        if (reserved) {
          _showWaitlistBottomSheet(number);
        } else {
          setState(() {
            _selectedTable = number;
            BookingDraftState.instance.updateTable(number, floor: _selectedFloor, seating: 'Indoor');
          });
        }
      },
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // Outer Chair Backrests
            if (isTwoSeater) ...[
              // 2-seater chairs: Top & Bottom
              Positioned(
                top: 0,
                child: Container(
                  width: 22,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                child: Container(
                  width: 22,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
            ] else if (!isRectangle) ...[
              // 4-seater chairs: Top, Bottom, Left, Right
              Positioned(
                top: 0,
                child: Container(
                  width: 22,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                child: Container(
                  width: 22,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                child: Container(
                  width: 4.5,
                  height: 22,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                child: Container(
                  width: 4.5,
                  height: 22,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
            ] else ...[
              // Wide 6-seater rectangle table chairs
              Positioned(
                top: 0,
                left: 24,
                child: Container(
                  width: 24,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 24,
                child: Container(
                  width: 24,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 24,
                child: Container(
                  width: 24,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 24,
                child: Container(
                  width: 24,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                child: Container(
                  width: 4.5,
                  height: 22,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                child: Container(
                  width: 4.5,
                  height: 22,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF20232A) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: chairBorder, width: 1.2),
                  ),
                ),
              ),
            ],

            // Main Table Shape
            Container(
              margin: const EdgeInsets.all(4),
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                color: tableBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: tableBorder,
                  width: selected ? 2.0 : 1.2,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.gold.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: dark ? 0.2 : 0.03),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    '$number',
                    style: TextStyle(
                      fontFamily: 'BookEatSans',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                  if (selected)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.all(1.5),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: const Icon(
                          Icons.check_circle_rounded,
                          size: 13,
                          color: AppColors.goldDeep,
                        ),
                      ),
                    ),
                  if (isWaitlisted && !selected)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.all(1.5),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFF5B800),
                        ),
                        child: const Icon(
                          Icons.hourglass_bottom_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendDot({
    required Color color,
    required Color borderColor,
    required String label,
    required bool dark,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: borderColor),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'BookEatSans',
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: dark ? Colors.white70 : const Color(0xFF5A5C60),
          ),
        ),
      ],
    );
  }
}

class PreOrderScreen extends StatelessWidget {
  const PreOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PreOrderMenuScreen();
  }
}

class PreOrderMenuScreen extends StatefulWidget {
  const PreOrderMenuScreen({super.key});

  @override
  State<PreOrderMenuScreen> createState() => _PreOrderMenuScreenState();
}

class _PreOrderMenuScreenState extends State<PreOrderMenuScreen> {
  final Map<int, int> _quantities = <int, int>{};
  bool _initializedSample = false;
  String _selectedCategory = "All";
  List<Dish> _dishes = [];
  bool _isLoading = true;
  bool _isVipMember = false;
  final MembershipRepository _membershipRepository = MembershipRepository();

  static const List<Dish> _defaultDishes = [
    Dish(
      id: 'fb-1',
      name: 'Paneer Butter Masala',
      description: 'Rich and creamy cottage cheese curry with butter and spices.',
      price: 240,
      image: 'assets/images/Chinese/cuisine_indian.png',
      badge: 'Bestseller',
      category: 'Meals',
    ),
    Dish(
      id: 'fb-2',
      name: 'Ghee Podi Roast Dosa',
      description: 'Crispy fermented crepe served with spicy podi and pure ghee.',
      price: 130,
      image: 'assets/images/Chinese/cuisine_healthy.png',
      badge: 'Popular',
      category: 'Dosa',
    ),
    Dish(
      id: 'fb-3',
      name: 'Special Chicken Biryani',
      description: 'Aromatic basmati rice cooked with succulent chicken and spices.',
      price: 320,
      image: 'assets/images/Chinese/cuisine_mexican.png',
      badge: "Chef's Special",
      category: 'Biryani',
    ),
    Dish(
      id: 'fb-4',
      name: 'Mini Tiffin (Idli & Vada)',
      description: 'Soft steamed idlis served with crispy medu vada and 3 chutneys.',
      price: 110,
      image: 'assets/images/Chinese/cuisine_healthy.png',
      badge: 'Morning Special',
      category: 'Idli',
    ),
    Dish(
      id: 'fb-5',
      name: 'Gulab Jamun with Ice Cream',
      description: 'Warm melt-in-mouth milk dumplings served with vanilla scoop.',
      price: 90,
      image: 'assets/images/Chinese/cuisine_italian.png',
      badge: 'Sweet',
      category: 'Desserts',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _isVipMember = BookingDraftState.instance.isMembershipMember;
    _fetchMenu();
    _loadMembership();
  }

  Future<void> _loadMembership() async {
    try {
      final status = await _membershipRepository.current();
      if (!mounted) return;
      setState(() => _isVipMember = status.active);
      BookingDraftState.instance.toggleMembership(status.active);
      if (!status.active) {
        setState(() => _quantities.clear());
        BookingDraftState.instance.clearPreOrder();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isVipMember = false);
      BookingDraftState.instance.toggleMembership(false);
      setState(() => _quantities.clear());
      BookingDraftState.instance.clearPreOrder();
    }
  }

  Future<void> _fetchMenu() async {
    final restId = BookingDraftState.instance.restaurant?.id ?? '';
    if (restId.isNotEmpty) {
      final dishes = await MenuRepository().getRestaurantMenu(restId);
      if (mounted) {
        setState(() {
          _dishes = dishes.isNotEmpty ? dishes : _defaultDishes;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _dishes = _defaultDishes;
          _isLoading = false;
        });
      }
    }
  }

  static const _dishCategories = <Map<String, dynamic>>[
    {
      'name': 'All',
      'image': 'assets/images/Chinese/cuisine_indian.png',
      'icon': Icons.restaurant_rounded,
    },
    {
      'name': 'Idli',
      'image': 'assets/images/Chinese/cuisine_healthy.png',
      'icon': Icons.breakfast_dining,
    },
    {
      'name': 'Dosa',
      'image': 'assets/images/Chinese/cuisine_indian.png',
      'icon': Icons.bakery_dining,
    },
    {
      'name': 'Tea',
      'image': 'assets/images/Chinese/cuisine_continental.png',
      'icon': Icons.emoji_food_beverage,
    },
    {
      'name': 'Vada',
      'image': 'assets/images/Chinese/cuisine_thai.png',
      'icon': Icons.donut_large,
    },
    {
      'name': 'Biryani',
      'image': 'assets/images/Chinese/cuisine_mexican.png',
      'icon': Icons.rice_bowl,
    },
    {
      'name': 'Meals',
      'image': 'assets/images/Chinese/cuisine_chinese.png',
      'icon': Icons.dinner_dining,
    },
    {
      'name': 'Parotta',
      'image': 'assets/images/Chinese/cuisine_seafood.png',
      'icon': Icons.flatware,
    },
    {
      'name': 'Desserts',
      'image': 'assets/images/Chinese/cuisine_italian.png',
      'icon': Icons.icecream,
    },
  ];

  int get _totalAmount => _quantities.entries.fold<int>(
        0,
        (total, entry) {
          if (entry.key < _dishes.length) {
            return total + _dishes[entry.key].price.toInt() * entry.value;
          }
          return total;
        },
      );

  void _addDish(int index) {
    if (!_isVipMember) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Pre-ordering food is exclusive to VIP Members. Upgrade to pre-order food.'),
          action: SnackBarAction(
            label: 'UPGRADE',
            textColor: AppColors.goldDeep,
            onPressed: () => Navigator.pushNamed(context, AppRoutes.vipMembership),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _quantities[index] = (_quantities[index] ?? 0) + 1);
  }

  void _removeDish(int index) {
    if (!_isVipMember) return;
    setState(() {
      final current = _quantities[index] ?? 0;
      if (current <= 1) {
        _quantities.remove(index);
      } else {
        _quantities[index] = current - 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(_isVipMember ? 'Pre-Order Menu' : 'Restaurant Menu')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final dishesToDisplay = _selectedCategory.isEmpty || _selectedCategory == 'All'
        ? _dishes
        : _dishes.where((d) =>
            d.category.toLowerCase().contains(_selectedCategory.toLowerCase()) ||
            d.name.toLowerCase().contains(_selectedCategory.toLowerCase())
          ).toList();
    final recommendedDishes = dishesToDisplay.isNotEmpty ? dishesToDisplay : _dishes;

    if (!_initializedSample && _dishes.isNotEmpty) {
      _initializedSample = true;
    }

    return Scaffold(
      appBar: AppBar(title: Text(_isVipMember ? 'Pre-Order Menu' : 'Restaurant Menu')),
      body: ResponsiveBody(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            const BookingProgress(activeStep: 2),
            const RestaurantBookingHeader(showTable: false),
            const SizedBox(height: 16),
            SurfaceCard(
              padding: const EdgeInsets.all(14),
              color: _isVipMember
                  ? AppColors.gold.withValues(alpha: 0.08)
                  : (dark ? const Color(0xFF1E2125) : const Color(0xFFF8FAFC)),
              child: Row(
                children: <Widget>[
                  Icon(
                    _isVipMember ? Icons.workspace_premium_rounded : Icons.menu_book_rounded,
                    color: AppColors.goldDeep,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _isVipMember
                              ? 'DiniBee VIP Member · Pre-Order Unlocked ✓'
                              : 'Restaurant Menu (Preview Only)',
                          style: TextStyle(
                            fontFamily: 'BookEatSans',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isVipMember
                              ? 'Pre-order your meal now. Food will be served fresh right after you arrive.'
                              : 'Browse dishes for your visit. Pre-ordering meals in advance is exclusive to VIP Members.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (!_isVipMember) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.vipMembership),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.gold.withValues(alpha: 0.15),
                        foregroundColor: AppColors.goldDeep,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('UPGRADE', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('Categories', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            SizedBox(
              height: 104,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _dishCategories.length,
                itemBuilder: (context, index) {
                  final cat = _dishCategories[index];
                  final name = cat['name'] as String;
                  final image = cat['image'] as String;
                  final icon = cat['icon'] as IconData;
                  final selected = name == _selectedCategory;

                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = name),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 68,
                            height: 68,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: dark ? const Color(0xFF1E2125) : Colors.white,
                              border: Border.all(
                                color: selected
                                    ? AppColors.goldDeep
                                    : (dark ? Colors.white24 : const Color(0xFFE2E8F0)),
                                width: selected ? 3.0 : 1.2,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: selected
                                      ? AppColors.gold.withValues(alpha: 0.4)
                                      : Colors.black.withValues(alpha: 0.06),
                                  blurRadius: selected ? 10 : 4,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                image,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: AppColors.gold.withValues(alpha: 0.15),
                                  child: Icon(icon, color: AppColors.goldDeep, size: 28),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontFamily: 'BookEatSans',
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                              color: selected
                                  ? AppColors.goldDeep
                                  : (dark ? Colors.white70 : const Color(0xFF334155)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            Text('Recommended Dishes',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            SizedBox(
              height: 210,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recommendedDishes.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final dish = recommendedDishes[index];
                  final originalIndex = _dishes.indexOf(dish);
                  final targetIndex = originalIndex >= 0 ? originalIndex : index;
                  return _RecommendedDishCard(
                    dish: dish,
                    isVipMember: _isVipMember,
                    onAdd: () {
                      if (_isVipMember) {
                        _addDish(targetIndex);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${dish.name} added to pre-order')),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Pre-ordering food is exclusive to VIP Members. Upgrade to pre-order.'),
                            action: SnackBarAction(
                              label: 'UPGRADE',
                              textColor: AppColors.goldDeep,
                              onPressed: () => Navigator.pushNamed(context, AppRoutes.vipMembership),
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            if (_isVipMember) ...[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Your Pre-Order (${_quantities.length} Items)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (_quantities.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => setState(_quantities.clear),
                      icon: const Icon(Icons.delete_outline_rounded, size: 17),
                      label: const Text('Clear All'),
                      style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (_quantities.isEmpty)
                SurfaceCard(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No dishes selected yet. Tap "+ Add" above to pre-order food.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                )
              else
                SurfaceCard(
                  child: Column(
                    children: _quantities.entries.map((entry) {
                      final dish = (entry.key < _dishes.length) ? _dishes[entry.key] : null;
                      if (dish == null) return const SizedBox.shrink();
                      return OrderLine(
                        dish: dish,
                        quantity: entry.value,
                        onRemove: () => _removeDish(entry.key),
                        onAdd: () => _addDish(entry.key),
                      );
                    }).toList(),
                  ),
                ),
              const SizedBox(height: 12),
              SurfaceCard(
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '${_quantities.values.fold(0, (a, b) => a + b)} items selected',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('Total Amount:  '),
                    Text(
                      '₹$_totalAmount',
                      style: const TextStyle(
                        color: AppColors.goldDeep,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              SurfaceCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.table_bar_rounded, color: AppColors.goldDeep, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dine-in Order Mode (Non-Member)',
                                style: TextStyle(
                                  fontFamily: 'BookEatSans',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'You are viewing the restaurant menu for planning. Place your food order directly with your table server when dining at the restaurant.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.gold.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.workspace_premium_rounded, color: AppColors.goldDeep, size: 20),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Want food ready on your table when you arrive? Upgrade to VIP to pre-order.',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(context, AppRoutes.vipMembership),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('UPGRADE',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: AppColors.goldDeep)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BookingFooter(
        label: 'CONTINUE TO CONFIRM',
        trailing: _isVipMember && _totalAmount > 0 ? '₹$_totalAmount' : null,
        onPressed: () {
          if (_isVipMember) {
            final selectedDishes = <Dish, int>{};
            _quantities.forEach((index, qty) {
              if (index < _dishes.length && qty > 0) {
                selectedDishes[_dishes[index]] = qty;
              }
            });
            BookingDraftState.instance.setPreOrder(selectedDishes);
          } else {
            BookingDraftState.instance.clearPreOrder();
          }
          Navigator.pushNamed(context, AppRoutes.confirmBooking);
        },
      ),
    );
  }
}

class _RecommendedDishCard extends StatelessWidget {
  const _RecommendedDishCard({
    required this.dish,
    required this.onAdd,
    this.isVipMember = true,
  });

  final Dish dish;
  final VoidCallback onAdd;
  final bool isVipMember;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 154,
      child: SurfaceCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(14)),
                    child: BackendImage(
                      dish.image,
                      fit: BoxFit.cover,
                      fallbackAsset: 'assets/images/chef_cooking.png',
                    ),
                  ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: IconButton.filled(
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints.tightFor(width: 30, height: 30),
                      style:
                          IconButton.styleFrom(backgroundColor: Colors.white),
                      onPressed: () {},
                      icon: const Icon(Icons.favorite_border,
                          color: Colors.black87, size: 17),
                    ),
                  ),
                  if (dish.badge != null)
                    Positioned(
                      left: 7,
                      top: 7,
                      child: StatusPill(
                          label: dish.badge!, color: AppColors.goldDeep),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    dish.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                  Text(
                    dish.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontSize: 9),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: <Widget>[
                      Text('₹${dish.price.toInt()}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      const Spacer(),
                      InkWell(
                        onTap: onAdd,
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: isVipMember
                                ? AppColors.gold.withValues(alpha: 0.15)
                                : Colors.grey.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: isVipMember
                                  ? AppColors.goldDeep.withValues(alpha: 0.3)
                                  : Colors.grey.withValues(alpha: 0.25),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                isVipMember ? Icons.add_rounded : Icons.lock_outline_rounded,
                                color: isVipMember ? AppColors.goldDeep : Colors.grey.shade700,
                                size: 13,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                isVipMember ? 'Add' : 'Dine-in',
                                style: TextStyle(
                                  color: isVipMember ? AppColors.goldDeep : Colors.grey.shade700,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ConfirmBookingScreen extends StatefulWidget {
  const ConfirmBookingScreen({super.key});

  @override
  State<ConfirmBookingScreen> createState() => _ConfirmBookingScreenState();
}

class _ConfirmBookingScreenState extends State<ConfirmBookingScreen> {
  int _selectedPaymentMethod = 0;
  bool _isSubmitting = false;

  static const _paymentMethods = <Map<String, dynamic>>[
    {'name': 'UPI (Google Pay / PhonePe / Paytm)', 'icon': Icons.account_balance_wallet_rounded, 'color': Color(0xFF10B981)},
    {'name': 'Credit / Debit Card', 'icon': Icons.credit_card_rounded, 'color': Color(0xFF3B82F6)},
    {'name': 'Net Banking', 'icon': Icons.account_balance_rounded, 'color': Color(0xFF8B5CF6)},
    {'name': 'Pay at Restaurant Counter', 'icon': Icons.payments_rounded, 'color': AppColors.goldDeep},
    {'name': 'Cash on Delivery', 'icon': Icons.local_shipping_rounded, 'color': Color(0xFFF59E0B)},
  ];

  @override
  Widget build(BuildContext context) {
    final draft = BookingDraftState.instance;
    final dark = Theme.of(context).brightness == Brightness.dark;

    final loyalty = LoyaltyProvider.of(context);
    final userPoints = loyalty.account.pointsBalance;
    final walletBalance = loyalty.walletBalance;

    final hasPreOrder = draft.hasPreOrder;
    final double baseSubtotal = draft.preOrderSubtotal;
    final double gst = hasPreOrder ? (baseSubtotal * 0.05).roundToDouble() : 0.0;
    final double serviceFee = hasPreOrder ? 35.0 : 0.0;
    final double payableAmount = baseSubtotal + gst + serviceFee;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Booking')),
      body: ResponsiveBody(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 18),
          children: <Widget>[
            const BookingProgress(activeStep: 3),
            const RestaurantBookingHeader(showTable: false),
            const SizedBox(height: 14),
            Text('Booking Details',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 7),
            ListenableBuilder(
              listenable: BookingDraftState.instance,
              builder: (context, _) {
                final d = BookingDraftState.instance;
                return SurfaceCard(
                  child: Column(
                    children: <Widget>[
                      BookingInfoRow(
                          icon: Icons.calendar_month_outlined,
                          label: 'Date & Time',
                          value: d.dateTimeText),
                      const Divider(height: 1),
                      BookingInfoRow(
                          icon: Icons.groups_2_outlined,
                          label: 'Guests',
                          value: d.guestsText),
                      const Divider(height: 1),
                      BookingInfoRow(
                          icon: Icons.note_alt_outlined,
                          label: 'Special Request',
                          value: d.specialRequest.isNotEmpty ? d.specialRequest : 'None'),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    hasPreOrder
                        ? 'Pre-Ordered Items (${draft.preOrderItems.length})'
                        : (draft.isMembershipMember ? 'Pre-Ordered Meal' : 'Restaurant Menu'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.preOrder),
                  icon: Icon(
                    hasPreOrder
                        ? Icons.edit_outlined
                        : (draft.isMembershipMember ? Icons.add_circle_outline : Icons.menu_book_outlined),
                    size: 16,
                  ),
                  label: Text(
                    hasPreOrder
                        ? 'Edit'
                        : (draft.isMembershipMember ? 'Add Items' : 'View Menu'),
                  ),
                ),
              ],
            ),
            if (hasPreOrder)
              SurfaceCard(
                child: Column(
                  children: <Widget>[
                    ...draft.preOrderItems.entries.map((entry) {
                      final dish = entry.key;
                      final qty = entry.value;
                      final lineTotal = (dish.price * qty).toInt();
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.gold.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('${qty}x',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      color: AppColors.goldDeep)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(dish.name,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            ),
                            Text('₹$lineTotal',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ],
                        ),
                      );
                    }),
                    const Divider(height: 14),
                    AmountRow(
                      label: 'Pre-Order Subtotal',
                      amount: '₹${baseSubtotal.toInt()}',
                      emphasized: true,
                    ),
                  ],
                ),
              )
            else
              SurfaceCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.table_restaurant_rounded, color: AppColors.goldDeep, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Table Reservation Only',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            draft.isMembershipMember
                                ? 'No advance meal pre-ordered. Table booking is complimentary.'
                                : 'Order food directly at your table upon arrival. Table booking is complimentary.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Text('FREE',
                        style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.success, fontSize: 14)),
                  ],
                ),
              ),

            // Live DiniBee Wallet & Loyalty Balance Card
            if (hasPreOrder) ...[
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  const Icon(Icons.account_balance_wallet_rounded,
                      color: AppColors.goldDeep, size: 19),
                  const SizedBox(width: 6),
                  Text('DiniBee Wallet & Rewards',
                      style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
              const SizedBox(height: 7),
              SurfaceCard(
                color: dark ? const Color(0xFF1E2125) : const Color(0xFFFFFDF5),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.gold.withValues(alpha: 0.2),
                      child: const Icon(Icons.stars_rounded,
                          color: AppColors.goldDeep, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Loyalty Balance: $userPoints Points (₹${walletBalance.toStringAsFixed(2)})',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                          const Text(
                            'Eligible loyalty rewards are synced directly from your DiniBee account.',
                            style: TextStyle(fontSize: 10.5, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),
            Text('Payment Summary',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 7),
            if (hasPreOrder)
              SurfaceCard(
                child: Column(
                  children: <Widget>[
                    AmountRow(label: 'Pre-Order Subtotal', amount: '₹${baseSubtotal.toInt()}'),
                    AmountRow(label: 'GST for Food (5%)', amount: '₹${gst.toInt()}'),
                    AmountRow(label: 'Govt. Taxes & Service Fee', amount: '₹${serviceFee.toInt()}'),
                    const Divider(height: 1),
                    AmountRow(
                        label: 'Payable Amount',
                        amount: '₹${payableAmount.toInt()}',
                        emphasized: true),
                  ],
                ),
              )
            else
              const SurfaceCard(
                child: Column(
                  children: <Widget>[
                    AmountRow(label: 'Table Reservation Fee', amount: '₹0 (Complimentary)'),
                    AmountRow(label: 'Pre-Order Subtotal', amount: '₹0'),
                    AmountRow(label: 'Taxes & Service Fee', amount: '₹0'),
                    Divider(height: 1),
                    AmountRow(
                        label: 'Payable Now',
                        amount: '₹0',
                        emphasized: true),
                  ],
                ),
              ),

            if (payableAmount > 0) ...[
              const SizedBox(height: 12),
              Text('Select Payment Method',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...List.generate(_paymentMethods.length, (idx) {
                final item = _paymentMethods[idx];
                final isSelected = _selectedPaymentMethod == idx;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => setState(() => _selectedPaymentMethod = idx),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF1E2125) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.goldDeep
                              : (dark ? Colors.white12 : Colors.black12),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(item['icon'] as IconData,
                              color: item['color'] as Color, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item['name'] as String,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          Radio<int>(
                            value: idx,
                            groupValue: _selectedPaymentMethod,
                            activeColor: AppColors.goldDeep,
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedPaymentMethod = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ] else ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_outline_rounded, color: AppColors.success, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No advance payment required. Your table will be reserved immediately.',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),
            SurfaceCard(
              color: AppColors.gold.withValues(alpha: 0.07),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.verified_user_outlined,
                      color: AppColors.goldDeep),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'You can cancel or modify your booking up to 2 hours before the reservation time.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: () => showBookEatMessage(
                        context, 'Cancellation policy opened.'),
                    child: const Text('View Policy'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BookingFooter(
        label: _isSubmitting
            ? 'CONFIRMING...'
            : (payableAmount <= 0
                ? 'CONFIRM BOOKING'
                : (_selectedPaymentMethod >= 3 ? 'CONFIRM BOOKING' : 'PAY & CONFIRM BOOKING')),
        trailing: payableAmount <= 0 ? 'FREE' : '₹${payableAmount.toInt()}',
        onPressed: () {
          if (_isSubmitting) return;
          _submitBooking(
            context: context,
            draft: draft,
            loyalty: loyalty,
            payableAmount: payableAmount,
            hasPreOrder: hasPreOrder,
          );
        },
      ),
    );
  }

  Future<void> _submitBooking({
    required BuildContext context,
    required BookingDraftState draft,
    required LoyaltyProvider loyalty,
    required double payableAmount,
    required bool hasPreOrder,
  }) async {
    setState(() => _isSubmitting = true);
    final restId = draft.restaurant?.id ?? '';
    if (restId.isEmpty) {
      if (mounted) showBookEatMessage(context, 'Please select a restaurant first.');
      setState(() => _isSubmitting = false);
      return;
    }

    String tableId = '';
    String startsAt = draft.selectedStartsAtIso ?? '';

    // Always re-read availability immediately before creating the reservation.
    // This prevents a table selected for an older slot from being submitted.
    try {
      final selectedDate = draft.selectedDateDateTime ?? DateTime.now();
      final base = await AvailabilityRepository().getAvailabilityDetails(
        restaurantId: restId,
        date: selectedDate,
        guests: draft.guests,
      );
      if (startsAt.isEmpty && base.timeSlots.isNotEmpty) {
        final matching = base.timeSlots.firstWhere(
          (s) => s.displayTime == draft.selectedTime,
          orElse: () => base.timeSlots.first,
        );
        startsAt = matching.startsAt;
        draft.selectedStartsAtIso = startsAt;
      }
      if (startsAt.isNotEmpty) {
        final parsed = DateTime.tryParse(startsAt)?.toLocal();
        final timeParam = parsed == null
            ? null
            : '${parsed.hour.toString().padLeft(2, '0')}:${parsed.minute.toString().padLeft(2, '0')}';
        final exact = await AvailabilityRepository().getAvailabilityDetails(
          restaurantId: restId,
          date: selectedDate,
          guests: draft.guests,
          time: timeParam,
        );
        if (exact.tables.isNotEmpty) {
          tableId = exact.tables.first.id;
          draft.selectedTableId = tableId;
        }
      }
    } catch (e) {
      debugPrint('Final availability revalidation failed: $e');
    }

    if (tableId.isEmpty || startsAt.isEmpty) {
      if (mounted) {
        showBookEatMessage(context, 'This time is no longer available. Please choose another date or time.');
      }
      if (mounted) setState(() => _isSubmitting = false);
      return;
    }

    String? reservationId;
    try {
      final result = await ReservationRepository().createReservation(
        restaurantId: restId,
        tableId: tableId,
        startsAt: startsAt,
        guests: draft.guests,
        specialRequest: draft.specialRequest,
      );

      reservationId = result['id']?.toString() ?? '';
      if (reservationId.isEmpty) throw Exception('Reservation ID missing from backend');
      draft.lastCreatedReservationId = reservationId;

      // Persist the selected pre-order as a real backend food order linked to
      // this reservation. The owner app and customer booking details then read
      // the same order instead of relying on BookingDraftState/mock values.
      if (hasPreOrder) {
        final quantities = <String, int>{};
        draft.preOrderItems.forEach((dish, qty) {
          if (dish.id.isNotEmpty && qty > 0) quantities[dish.id] = qty;
        });
        await ReservationRepository().placeDineInOrder(
          reservationId: reservationId,
          restaurantId: restId,
          quantities: quantities,
          preOrder: true,
        );

        final cash = _selectedPaymentMethod >= 3;
        final payment = await PaymentRepository().createReservation(
          reservationId: reservationId,
          cash: cash,
        );
        if (!cash) {
          if (payment.publicKey.isEmpty || payment.gatewayOrderId.isEmpty) {
            throw Exception('Razorpay order is unavailable');
          }
          CustomerNotificationService.isCheckoutInProgress = true;
          CustomerNotificationService.pendingCheckoutOrderId = reservationId;
          final rp = await openRazorpayCheckout(
            key: payment.publicKey,
            orderId: payment.gatewayOrderId,
            amount: payment.amount,
            description: 'DiniBee table booking food preorder',
          );
          if (rp.paymentId.isEmpty || rp.signature.isEmpty) {
            throw Exception('Payment verification data missing');
          }
          await PaymentRepository().verify(
            paymentId: payment.id,
            gatewayPaymentId: rp.paymentId,
            signature: rp.signature,
          );
          draft.lastPaidAmount = payment.amount;
          CustomerNotificationService.onCheckoutSuccess(reservationId);
        } else {
          // Cash is only a pending intent until the restaurant confirms receipt.
          draft.lastPaidAmount = 0;
        }
      } else {
        draft.lastPaidAmount = 0;
      }

      await loyalty.loadBackendRewards();

      if (mounted) {
        Navigator.pushNamed(context, AppRoutes.bookingConfirmed);
      }
    } catch (e) {
      CustomerNotificationService.onCheckoutCancelled(reservationId ?? draft.lastCreatedReservationId);
      debugPrint('Failed to create reservation: $e');
      String msg = 'Failed to create reservation. Please try again.';
      if (e is DioException) {
        final resp = e.response?.data;
        if (resp is Map && resp['message'] != null) {
          msg = resp['message'].toString();
        } else if (e.response?.statusCode == 409) {
          msg = 'This time was just booked by another customer. Please choose another available time.';
          draft.selectedTableId = null;
        }
      }
      if (mounted) {
        showBookEatMessage(context, msg);
      }
    } finally {
      CustomerNotificationService.isCheckoutInProgress = false;
      CustomerNotificationService.pendingCheckoutOrderId = null;
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}

class BookingConfirmedScreen extends StatelessWidget {
  const BookingConfirmedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context, AppRoutes.home, (_) => false),
          icon: const Icon(Icons.close_rounded),
        ),
        actions: <Widget>[
          IconButton(
            onPressed: () =>
                showBookEatMessage(context, 'Booking link copied.'),
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: ResponsiveBody(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 18),
          children: <Widget>[
            const SizedBox(height: 5),
            const Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                    color: AppColors.success, shape: BoxShape.circle),
                child: Padding(
                  padding: EdgeInsets.all(13),
                  child:
                      Icon(Icons.check_rounded, color: Colors.white, size: 38),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Booking Confirmed!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              "We've sent the details to your email & SMS.",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),

            // DiniBee Points Credited Card
            Builder(
              builder: (context) {
                final loyalty = LoyaltyProvider.of(context);
                final pts = loyalty.account.pointsBalance;
                final walletVal = loyalty.walletBalance;
                return SurfaceCard(
                  color: AppColors.success.withValues(alpha: 0.08),
                  child: Row(
                    children: <Widget>[
                      const CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.success,
                        child: Icon(Icons.stars_rounded, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'DiniBee Loyalty & Wallet',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Live Balance: $pts Points (₹${walletVal.toStringAsFixed(2)})',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 18),
            Text("What's Next?",
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 9),
            const Row(
              children: <Widget>[
                Expanded(
                  child: _NextStepCard(
                    icon: Icons.mail_outline_rounded,
                    title: 'Confirmation Sent',
                    body: 'Booking details are in your inbox.',
                    color: AppColors.success,
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: _NextStepCard(
                    icon: Icons.notifications_none_rounded,
                    title: 'Reminder',
                    body: "We'll remind you before the booking.",
                    color: AppColors.goldDeep,
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: _NextStepCard(
                    icon: Icons.room_service_outlined,
                    title: 'Enjoy Your Meal!',
                    body: 'We look forward to serving you.',
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (BookingDraftState.instance.hasPreOrder) ...[
                  Text('Pre-Ordered Items (${BookingDraftState.instance.preOrderItems.length})',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 7),
                  SurfaceCard(
                    child: Column(
                      children: <Widget>[
                        ...BookingDraftState.instance.preOrderItems.entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Text('${entry.value}x ',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800, color: AppColors.goldDeep)),
                                Expanded(
                                    child: Text(entry.key.name,
                                        style: const TextStyle(fontWeight: FontWeight.w600))),
                                Text('₹${(entry.key.price * entry.value).toInt()}',
                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                              ],
                            ),
                          );
                        }),
                        const Divider(height: 14),
                        AmountRow(
                            label: 'Total Pre-Order Amount',
                            amount: '₹${BookingDraftState.instance.preOrderSubtotal.toInt()}',
                            emphasized: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                SurfaceCard(
                  child: Column(
                    children: <Widget>[
                      AmountRow(
                          label: 'Amount Paid',
                          amount: BookingDraftState.instance.lastPaidAmount > 0
                              ? '₹${BookingDraftState.instance.lastPaidAmount.toInt()}'
                              : '₹0 (Complimentary)',
                          emphasized: true,
                          success: true),
                      const Divider(height: 1),
                      BookingInfoRow(
                          icon: Icons.qr_code_rounded,
                          label: 'Booking Reference',
                          value: BookingDraftState.instance.lastCreatedReservationId != null &&
                                  BookingDraftState.instance.lastCreatedReservationId!.length >= 8
                              ? BookingDraftState.instance.lastCreatedReservationId!.substring(0, 8).toUpperCase()
                              : 'CONFIRMED'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => showBookEatMessage(
                        context, 'Booking added to calendar.'),
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: const Text('Add to Calendar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.bookingDateTime),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Modify Booking'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.myBookings,
                (_) => false,
              ),
              child: const Text('VIEW MY BOOKINGS'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 1),
    );
  }
}

class _NextStepCard extends StatelessWidget {
  const _NextStepCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 11),
      child: Column(
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(icon, size: 22, color: color),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 3),
          Text(
            body,
            textAlign: TextAlign.center,
            maxLines: 3,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 8.5),
          ),
        ],
      ),
    );
  }
}
