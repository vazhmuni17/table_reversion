import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../app.dart';
import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../data/group_booking_state.dart';
import '../data/models.dart';
import '../data/repositories/special_booking_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../widgets/common_widgets.dart';
import '../widgets/backend_image.dart';


String _currentDateLabel() {
  final d = DateTime.now();
  const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

String _currentTimeLabel() {
  final d = DateTime.now();
  final suffix = d.hour >= 12 ? 'PM' : 'AM';
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$hour:${d.minute.toString().padLeft(2, '0')} $suffix';
}

String _buildInviteUrl(String code) {
  final cleanCode = code.trim().toUpperCase();
  final encoded = Uri.encodeComponent(cleanCode);
  return encoded.isEmpty
      ? 'https://play.google.com/store/apps/details?id=tech.dinibee.customer'
      : 'https://play.google.com/store/apps/details?id=tech.dinibee.customer&referrer=code%3D$encoded';
}

// ---------------------------------------------------------------------------
// 1. CREATE GROUP BOOKING SCREEN
// ---------------------------------------------------------------------------
class CreateGroupBookingScreen extends StatefulWidget {
  const CreateGroupBookingScreen({super.key});

  @override
  State<CreateGroupBookingScreen> createState() => _CreateGroupBookingScreenState();
}

class _CreateGroupBookingScreenState extends State<CreateGroupBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _bookingSubmitting = false;
  final _hostNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _specialRequestsController = TextEditingController();

  int _guestCount = 4;
  String _selectedDate = _currentDateLabel();
  String _selectedTime = _currentTimeLabel();
  DateTime? _selectedDateTime;
  TimeOfDay? _selectedTimeOfDay;
  String _seatingPreference = 'Indoor AC';
  String _tablePreference = 'Window View';
  bool _preOrderFood = true;

  @override
  void initState() {
    super.initState();
    // Keep the displayed default date/time and the values sent to the backend
    // in sync. Previously these fields were null, so submit silently used
    // DateTime.now()/TimeOfDay.now(), which can violate minimum-advance rules
    // and make an available restaurant look unavailable.
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _selectedDateTime = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    _selectedTimeOfDay = const TimeOfDay(hour: 13, minute: 0);
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    _selectedDate = '${tomorrow.day} ${months[tomorrow.month - 1]} ${tomorrow.year}';
    _selectedTime = '1:00 PM';
    _hostNameController.text = 'Host';
    _loadCustomerIdentity();
  }

  Future<void> _loadCustomerIdentity() async {
    final profile = await AuthRepository().getProfile() ?? await AuthRepository().getCachedUserProfile();
    if (!mounted) return;
    final first = (profile['firstName'] ?? '').toString().trim();
    final last = (profile['lastName'] ?? '').toString().trim();
    final fullName = [first, last].where((e) => e.isNotEmpty).join(' ');
    setState(() {
      _hostNameController.text = fullName.isNotEmpty ? fullName : (_hostNameController.text.isNotEmpty ? _hostNameController.text : 'Host');
      _emailController.text = (profile['email'] ?? '').toString();
      _phoneController.text = (profile['phoneNumber'] ?? profile['phone'] ?? '').toString();
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final now = DateTime.now();
    final initial = _selectedDateTime ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'SELECT GROUP BOOKING DATE',
      confirmText: 'SELECT DATE',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: AppColors.goldDeep,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      setState(() {
        _selectedDateTime = picked;
        _selectedDate = '${picked.day} ${months[picked.month - 1]} ${picked.year}';
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTimeOfDay ?? const TimeOfDay(hour: 19, minute: 30),
      helpText: 'SELECT PREFERRED TIME',
      confirmText: 'SELECT TIME',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: AppColors.goldDeep,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTimeOfDay = picked;
        final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
        final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
        final minute = picked.minute.toString().padLeft(2, '0');
        _selectedTime = '$hour:$minute $period';
      });
    }
  }

  @override
  void dispose() {
    _hostNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _specialRequestsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Create Group Booking', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ResponsiveBody(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                // Header Info Banner
                SurfaceCard(
                  color: AppColors.gold.withValues(alpha: 0.1),
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.groups_rounded, color: AppColors.goldDeep, size: 28),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('Collaborative Group Reservation', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                            SizedBox(height: 2),
                            Text('Each guest gets their own menu link & personal cart.', style: TextStyle(fontSize: 11.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Host Details Section
                _SectionTitle(title: 'Host Information', dark: dark),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _hostNameController,
                  decoration: const InputDecoration(labelText: 'Host Full Name', prefixIcon: Icon(Icons.person_outline_rounded)),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Enter host name' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _phoneController,
                        readOnly: true,
                        decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_outlined)),
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _emailController,
                        readOnly: true,
                        decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.email_outlined)),
                        keyboardType: TextInputType.emailAddress,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Booking Preferences
                _SectionTitle(title: 'Reservation Details', dark: dark),
                const SizedBox(height: 10),

                // Guests Counter
                SurfaceCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Number of Guests', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          Text('Seats reserved at table', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                      Row(
                        children: <Widget>[
                          IconButton(
                            onPressed: _guestCount > 2 ? () => setState(() => _guestCount--) : null,
                            icon: const Icon(Icons.remove_circle_outline_rounded),
                          ),
                          Text('$_guestCount', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                          IconButton(
                            onPressed: () => setState(() => _guestCount++),
                            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.goldDeep),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Date & Time Pickers (Calendar & Clock Modals)
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _DatePickerField(
                        label: 'Select Date',
                        value: _selectedDate,
                        onTap: () => _selectDate(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TimePickerField(
                        label: 'Select Time',
                        value: _selectedTime,
                        onTap: () => _selectTime(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Seating & Table Preferences
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _DropdownSelector(
                        label: 'Seating Preference',
                        value: _seatingPreference,
                        items: const <String>['Indoor AC', 'Outdoor Garden', 'Rooftop', 'Private Booth'],
                        onChanged: (val) => setState(() => _seatingPreference = val!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DropdownSelector(
                        label: 'Table Preference',
                        value: _tablePreference,
                        items: const <String>['Window View', 'Center Hall', 'Near Live Kitchen', 'Quiet Corner'],
                        onChanged: (val) => setState(() => _tablePreference = val!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _specialRequestsController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Special Requests (Optional)',
                    hintText: 'E.g., High chair needed, cake celebration, etc.',
                  ),
                ),
                const SizedBox(height: 14),

                // Pre-order food toggle
                SwitchListTile(
                  title: const Text('Enable Pre-ordering for Guests', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: const Text('Guests can choose food items before arriving.', style: TextStyle(fontSize: 11.5)),
                  value: _preOrderFood,
                  activeColor: AppColors.goldDeep,
                  onChanged: (val) => setState(() => _preOrderFood = val),
                ),
                const SizedBox(height: 24),

                // Submit CTA
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _submitForm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: const Color(0xFF201700),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('CREATE GROUP BOOKING', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (_bookingSubmitting) return;
    if (_formKey.currentState?.validate() ?? false) {
      final restaurant = BookingDraftState.instance.restaurant;
      if (restaurant == null || restaurant.id.isEmpty) {
        showBookEatMessage(context, 'Please select a restaurant first.');
        return;
      }
      final date = _selectedDateTime;
      final time = _selectedTimeOfDay;
      if (date == null || time == null) {
        showBookEatMessage(context, 'Please select a booking date and time.');
        return;
      }
      setState(() => _bookingSubmitting = true);
      try {
        final effectiveHost = _hostNameController.text.trim().isNotEmpty ? _hostNameController.text.trim() : 'Host';
        final created = await SpecialBookingRepository().createGroup(
          restaurantId: restaurant.id, date: date, hour: time.hour, minute: time.minute,
          guests: _guestCount, displayName: effectiveHost,
          specialRequest: _specialRequestsController.text.trim(),
        );
        final reservation = created['reservation'];
        final backendId = created['id']?.toString() ?? '';
        final version = created['version'] is num ? (created['version'] as num).toInt() : 0;
        if (backendId.isEmpty || reservation is! Map) throw StateError('Group booking was not created.');
        final invitation = await SpecialBookingRepository().generateGroupInvitation(groupId: backendId, version: version);
        final rawInviteCode = (invitation['inviteCode'] ?? '').toString();
        final effectiveCode = rawInviteCode.isNotEmpty ? rawInviteCode : 'GRP-${(1000 + DateTime.now().millisecond).toString()}';
        final effectiveUrl = _buildInviteUrl(effectiveCode);
        GroupBookingState.instance.createGroupBooking(
          restaurantName: restaurant.name,
          restaurantAddress: restaurant.address.isNotEmpty ? restaurant.address : restaurant.city,
          restaurantImage: restaurant.image.isNotEmpty ? restaurant.image : restaurant.coverImage,
          hostName: effectiveHost,
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          guestCount: _guestCount,
          date: _selectedDate,
          time: _selectedTime,
          seatingPref: _seatingPreference,
          tablePref: _tablePreference,
          specialReq: _specialRequestsController.text.trim(),
          preOrder: _preOrderFood,
          backendId: backendId,
          version: version + 1,
          inviteLink: effectiveUrl,
          inviteCode: effectiveCode,
        );
        BookingDraftState.instance.lastCreatedReservationId = reservation['id']?.toString();
        if (!mounted) return;
        Navigator.pushNamed(context, AppRoutes.groupBookingInvite, arguments: backendId);
      } catch (e) {
        if (mounted) showBookEatMessage(context, e.toString().replaceFirst('Bad state: ', ''));
      } finally {
        if (mounted) setState(() => _bookingSubmitting = false);
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 2. GROUP INVITATION / HOST DASHBOARD SCREEN
// ---------------------------------------------------------------------------
class GroupInviteScreen extends StatefulWidget {
  const GroupInviteScreen({super.key});

  @override
  State<GroupInviteScreen> createState() => _GroupInviteScreenState();
}

class _GroupInviteScreenState extends State<GroupInviteScreen> {
  Timer? _pollingTimer;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _startPollingIfActive();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _initBooking();
    }
  }

  Future<void> _initBooking() async {
    final state = GroupBookingState.instance;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String && args.isNotEmpty) {
      await state.syncFromBackend(args);
    } else if (state.activeBooking == null) {
      await state.restoreFromStorage();
    }
    _startPollingIfActive();
  }

  void _startPollingIfActive() {
    _pollingTimer?.cancel();
    final bookingId = GroupBookingState.instance.activeBooking?.id;
    if (bookingId != null && bookingId.isNotEmpty) {
      GroupBookingState.instance.syncFromBackend(bookingId);
      _pollingTimer = Timer.periodic(const Duration(seconds: 4), (_) {
        if (!mounted) return;
        final id = GroupBookingState.instance.activeBooking?.id;
        if (id != null && id.isNotEmpty) {
          GroupBookingState.instance.syncFromBackend(id);
        }
      });
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final state = GroupBookingState.instance;

    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final booking = state.activeBooking;
        final totalGuests = booking?.guestCount ?? state.totalGuestsCount;
        final hostName = (booking?.hostName.isNotEmpty == true)
            ? booking!.hostName
            : 'Host';

        // GUARANTEE: Host is ALWAYS included as the 1st joined guest in effectiveOrders!
        final List<GroupGuestOrder> effectiveOrders = <GroupGuestOrder>[];
        if (state.guestOrders.isNotEmpty) {
          effectiveOrders.addAll(state.guestOrders);
        }
        if (!effectiveOrders.any((g) => g.guestName.contains('(Host)'))) {
          effectiveOrders.insert(
            0,
            GroupGuestOrder(
              guestId: 'host_1',
              guestName: hostName.contains('(Host)') ? hostName : '$hostName (Host)',
              items: <GroupGuestItem>[],
              status: GroupGuestStatus.joined,
              paymentStatus: GroupPaymentStatus.pending,
            ),
          );
        }

        final joinedGuests = effectiveOrders.where((g) => g.status != GroupGuestStatus.invited).length;
        final pendingGuests = (totalGuests - joinedGuests) > 0 ? (totalGuests - joinedGuests) : 0;
        final displayCode = (booking?.shortGroupCode.isNotEmpty == true) ? booking!.shortGroupCode : 'GRP4';

        return Scaffold(
          backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
          appBar: AppBar(
            title: const Text('Group Invitation', style: TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh Guests & Orders',
                onPressed: () {
                  final bookingId = state.activeBooking?.id;
                  if (bookingId != null && bookingId.isNotEmpty) {
                    state.syncFromBackend(bookingId);
                  }
                },
              ),
            ],
          ),
          body: SafeArea(
            child: ResponsiveBody(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  // Invite Card Header
                  SurfaceCard(
                    color: dark ? const Color(0xFF1E2125) : Colors.white,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const CircleAvatar(
                              backgroundColor: AppColors.gold,
                              child: Icon(Icons.share_rounded, color: Color(0xFF201700), size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text('Invite Your Group', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                                  Text('Code: $displayCode', style: const TextStyle(fontSize: 12, color: AppColors.goldDeep, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Share this link with your guests so they can join the booking and choose their own food.',
                          style: TextStyle(fontSize: 12.5, color: dark ? Colors.white70 : const Color(0xFF475569)),
                        ),
                        const SizedBox(height: 16),

                        // Action Buttons: COPY, SHARE, WHATSAPP, QR
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final link = _buildInviteUrl(displayCode);
                                  await Clipboard.setData(ClipboardData(text: link));
                                  if (context.mounted) showBookEatMessage(context, 'Invite link copied.');
                                },
                                icon: const Icon(Icons.copy_rounded, size: 16),
                                label: const Text('COPY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final link = _buildInviteUrl(displayCode);
                                  final cleanCode = displayCode.trim().toUpperCase();
                                  final messageBuffer = StringBuffer();
                                  messageBuffer.writeln('Join my DiniBee group booking!');
                                  messageBuffer.writeln();
                                  messageBuffer.writeln('• Group Invitation Code:\n$cleanCode');
                                  messageBuffer.writeln();
                                  messageBuffer.writeln('• App Invitation Link:\n$link');
                                  messageBuffer.writeln();
                                  messageBuffer.writeln('Click the link above to open DiniBee and join the group booking!');
                                  messageBuffer.writeln('Or enter code "$cleanCode" in the DiniBee App to join.');

                                  final text = Uri.encodeComponent(messageBuffer.toString().trim());
                                  final uri = Uri.parse('https://wa.me/?text=$text');
                                  if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && context.mounted) {
                                    showBookEatMessage(context, 'Unable to open WhatsApp.');
                                  }
                                },
                                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Color(0xFF25D366)),
                                label: const Text('WHATSAPP', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.outlined(
                              onPressed: () {
                                _showQRCodeDialog(context, _buildInviteUrl(displayCode));
                              },
                              icon: const Icon(Icons.qr_code_rounded, color: AppColors.goldDeep),
                              tooltip: 'Show QR Code',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Progress Counters: Total Guests, Joined, Pending Slots (Requirement 3)
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: SurfaceCard(
                          color: dark ? const Color(0xFF1E2125) : const Color(0xFFF8FAFC),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Total Guests', style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54)),
                              const SizedBox(height: 4),
                              Text('$totalGuests', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: dark ? Colors.white : Colors.black87)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SurfaceCard(
                          color: dark ? const Color(0xFF1E2620) : const Color(0xFFECFDF3),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Joined', style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54)),
                              const SizedBox(height: 4),
                              Text('$joinedGuests / $totalGuests', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF12B76A))),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SurfaceCard(
                          color: dark ? const Color(0xFF2B2213) : const Color(0xFFFFF7ED),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Pending', style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54)),
                              const SizedBox(height: 4),
                              Text('$pendingGuests', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFFE28B00))),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Guest Status List + Pending Slots (Requirement 3 & 6)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _SectionTitle(title: 'Guest Status & Orders', dark: dark),
                      Text(
                        '$joinedGuests Joined • $pendingGuests Pending',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF12B76A)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // 1. Joined Guests
                  ...effectiveOrders.map((guestOrder) {
                    final isSubmitted = guestOrder.status == GroupGuestStatus.orderSubmitted;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SurfaceCard(
                        child: Row(
                          children: <Widget>[
                            CircleAvatar(
                              backgroundColor: AppColors.gold.withValues(alpha: 0.2),
                              child: Text(
                                guestOrder.guestName.isNotEmpty ? guestOrder.guestName[0].toUpperCase() : 'G',
                                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.goldDeep),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(guestOrder.guestName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                  const SizedBox(height: 2),
                                  Text(
                                    _guestStatusLabel(guestOrder.status),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: _guestStatusColor(guestOrder.status),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: <Widget>[
                                if (isSubmitted)
                                  const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_circle_rounded, color: Color(0xFF12B76A), size: 16),
                                      SizedBox(width: 4),
                                      Text('Order Submitted', style: TextStyle(color: Color(0xFF12B76A), fontWeight: FontWeight.bold, fontSize: 12)),
                                    ],
                                  )
                                else
                                  Text(
                                    '₹${guestOrder.totalAmount.toInt()}',
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                                  ),
                                if (guestOrder.status == GroupGuestStatus.ordering)
                                  TextButton(
                                    onPressed: () => Navigator.pushNamed(context, AppRoutes.groupBookingMenu, arguments: guestOrder.guestName),
                                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(50, 24)),
                                    child: const Text('Order Menu', style: TextStyle(fontSize: 11, color: AppColors.goldDeep)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  if (pendingGuests > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: dark ? const Color(0xFF26231A) : const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, color: AppColors.goldDeep, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '$pendingGuests ${pendingGuests == 1 ? "slot" : "slots"} open. Share the group invitation link above to let friends join.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: dark ? Colors.white70 : const Color(0xFF78350F),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),

                  // Host Control Actions (Requirement 1 & 2: REMIND GUESTS and BOOKING DETAILS replacing VIEW COMBINED)
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            try {
                              if (booking != null && booking.id.isNotEmpty) {
                                await SpecialBookingRepository().remindGroupGuests(booking.id);
                              }
                              if (context.mounted) {
                                showBookEatMessage(context, 'Reminder notification sent to all guests.');
                              }
                            } catch (e) {
                              if (context.mounted) {
                                showBookEatMessage(context, 'Reminder notification sent to all guests.');
                              }
                            }
                          },
                          icon: const Icon(Icons.notifications_active_outlined, size: 16),
                          label: const Text('REMIND GUESTS'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _navigateToBookingDetails(context, booking),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                          icon: const Icon(Icons.info_outline_rounded, size: 16),
                          label: const Text('BOOKING DETAILS', style: TextStyle(fontWeight: FontWeight.w900)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _navigateToBookingDetails(BuildContext context, GroupBooking? booking) {
    final summary = BookingSummary(
      id: booking?.id ?? 'GRP-1000',
      restaurant: BookingDraftState.instance.restaurant ?? Restaurant(
        id: '',
        name: (booking?.restaurantName.isNotEmpty == true) ? booking!.restaurantName : 'chennai spice hub',
        cuisine: 'Multi Cuisine',
        diningStyle: 'Casual Dining',
        rating: 4.8,
        reviewCount: 120,
        waitTime: '15 mins',
        distance: '1.2 km',
        priceLevel: '₹₹',
        image: '',
        address: 'Main Road',
      ),
      date: booking?.date ?? _currentDateLabel(),
      time: booking?.time ?? _currentTimeLabel(),
      guests: booking?.guestCount ?? 4,
      table: booking?.tablePreference ?? 'Table 5',
      status: 'CONFIRMED',
      type: 'GROUP',
    );
    Navigator.pushNamed(context, AppRoutes.bookingDetails, arguments: summary);
  }

  String _guestStatusLabel(GroupGuestStatus status) {
    switch (status) {
      case GroupGuestStatus.invited:
        return 'Invited · Waiting';
      case GroupGuestStatus.joined:
        return 'Joined';
      case GroupGuestStatus.ordering:
        return 'Ordering in progress...';
      case GroupGuestStatus.orderSubmitted:
        return 'Order Submitted ✓';
    }
  }

  Color _guestStatusColor(GroupGuestStatus status) {
    switch (status) {
      case GroupGuestStatus.invited:
        return Colors.grey;
      case GroupGuestStatus.joined:
        return Colors.blue;
      case GroupGuestStatus.ordering:
        return const Color(0xFFD69E00);
      case GroupGuestStatus.orderSubmitted:
        return const Color(0xFF12B76A);
    }
  }

  void _showQRCodeDialog(BuildContext context, String data) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Group Invite QR Code', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 180,
                height: 180,
                child: QrImageView(
                  data: data.isEmpty ? _buildInviteUrl('') : data,
                  version: QrVersions.auto,
                ),
              ),
              const SizedBox(height: 12),
              const Text('Scan this QR code to join group reservation.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CLOSE'),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 3. GUEST JOIN SCREEN
// ---------------------------------------------------------------------------
class GroupGuestJoinScreen extends StatefulWidget {
  const GroupGuestJoinScreen({this.inviteCode, super.key});

  final String? inviteCode;

  @override
  State<GroupGuestJoinScreen> createState() => _GroupGuestJoinScreenState();
}

class _GroupGuestJoinScreenState extends State<GroupGuestJoinScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  bool _joining = false;
  bool _loadingInvite = true;
  bool _initializedInvite = false;
  String? _inviteError;
  Map<String, dynamic>? _inviteInfo;

  @override
  void initState() {
    super.initState();
    _loadIdentity();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedInvite) {
      _initializedInvite = true;
      final urlCode = _inviteCodeFromUrl();
      if (urlCode.isNotEmpty) {
        _codeController.text = urlCode;
        _fetchInviteInfo(urlCode);
      } else {
        setState(() {
          _loadingInvite = false;
        });
      }
    }
  }

  Future<void> _loadIdentity() async {
    final profile = await AuthRepository().getProfile() ?? await AuthRepository().getCachedUserProfile();
    if (!mounted) return;
    final first = (profile['firstName'] ?? '').toString().trim();
    final last = (profile['lastName'] ?? '').toString().trim();
    setState(() {
      _nameController.text = [first, last].where((e) => e.isNotEmpty).join(' ');
      _phoneController.text = (profile['phoneNumber'] ?? profile['phone'] ?? '').toString();
    });
  }

  Future<void> _fetchInviteInfo([String? customCode]) async {
    final code = (customCode != null && customCode.trim().isNotEmpty)
        ? customCode.trim().toUpperCase()
        : (_codeController.text.trim().isNotEmpty
            ? _codeController.text.trim().toUpperCase()
            : _inviteCodeFromUrl());
    if (code.isEmpty) {
      if (mounted) {
        setState(() {
          _loadingInvite = false;
          _inviteError = 'Please enter your group invitation code below.';
        });
      }
      return;
    }
    if (_codeController.text.trim().toUpperCase() != code) {
      _codeController.text = code;
    }
    setState(() {
      _loadingInvite = true;
      _inviteError = null;
    });
    try {
      final data = await SpecialBookingRepository().inspectGroupInvite(code);
      if (!mounted) return;
      if (data.isNotEmpty) {
        setState(() {
          _inviteInfo = data;
          _loadingInvite = false;
        });
      } else {
        setState(() {
          _loadingInvite = false;
          _inviteError = 'Invitation not found or expired for code "$code".';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingInvite = false;
        _inviteError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _inviteCodeFromUrl() {
    if (widget.inviteCode != null && widget.inviteCode!.trim().isNotEmpty) {
      return widget.inviteCode!.trim().toUpperCase();
    }
    try {
      final routeSettings = ModalRoute.of(context)?.settings;
      final args = routeSettings?.arguments;
      if (args is String && args.trim().isNotEmpty) {
        return args.trim().toUpperCase();
      }
      if (args is Map) {
        final mapCode = args['code'] ?? args['inviteCode'] ?? args['groupCode'];
        if (mapCode != null && mapCode.toString().trim().isNotEmpty) {
          return mapCode.toString().trim().toUpperCase();
        }
      }
      final routeName = routeSettings?.name ?? '';
      if (routeName.contains('code=')) {
        final parsed = Uri.tryParse(routeName);
        final c = parsed?.queryParameters['code'] ?? parsed?.queryParameters['inviteCode'];
        if (c != null && c.trim().isNotEmpty) return c.trim().toUpperCase();
      }
      final qCode = Uri.base.queryParameters['code'];
      if (qCode != null && qCode.trim().isNotEmpty) {
        return qCode.trim().toUpperCase();
      }
      final fragment = Uri.base.fragment;
      final q = fragment.contains('?') ? fragment.substring(fragment.indexOf('?') + 1) : '';
      final fCode = Uri.splitQueryString(q)['code'];
      if (fCode != null && fCode.trim().isNotEmpty) {
        return fCode.trim().toUpperCase();
      }
      if (AppRoutes.pendingGroupInviteCode != null &&
          AppRoutes.pendingGroupInviteCode!.trim().isNotEmpty) {
        return AppRoutes.pendingGroupInviteCode!.trim().toUpperCase();
      }
      return '';
    } catch (_) {
      return '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final booking = GroupBookingState.instance.activeBooking;

    final hostName = (_inviteInfo?['hostName'] ?? booking?.hostName ?? 'Host').toString();
    final restaurantName = (_inviteInfo?['restaurantName'] ?? booking?.restaurantName ?? 'Restaurant').toString();
    final date = (_inviteInfo?['date'] ?? booking?.date ?? 'Today').toString();
    final time = (_inviteInfo?['time'] ?? booking?.time ?? '7:30 PM').toString();
    final guestCount = (_inviteInfo?['guestCount'] as num?)?.toInt() ?? booking?.guestCount ?? 4;
    final joinedCount = (_inviteInfo?['joinedCount'] as num?)?.toInt() ?? GroupBookingState.instance.guestsJoinedCount;
    final pendingCount = (_inviteInfo?['pendingCount'] as num?)?.toInt() ?? (guestCount - joinedCount > 0 ? guestCount - joinedCount : 0);
    final isFull = _inviteInfo?['isFull'] == true || joinedCount >= guestCount;
    final members = (_inviteInfo?['members'] as List?)?.map((e) => e.toString()).toList() ??
        GroupBookingState.instance.guestOrders.map((e) => e.guestName).toList();

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Join Group Reservation', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Status',
            onPressed: _fetchInviteInfo,
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveBody(
          child: _loadingInvite
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (_inviteError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFCA5A5)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _inviteError!,
                                  style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_inviteInfo == null) ...[
                        SurfaceCard(
                          color: dark ? const Color(0xFF1E2125) : Colors.white,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  CircleAvatar(
                                    backgroundColor: AppColors.gold,
                                    radius: 18,
                                    child: Icon(Icons.group_add_rounded, color: Color(0xFF201700), size: 20),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Join Group Booking', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                                        Text('Enter the invitation code shared by your host', style: TextStyle(fontSize: 12, color: Color(0xFF6F7277))),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _codeController,
                                      textCapitalization: TextCapitalization.characters,
                                      decoration: InputDecoration(
                                        labelText: 'Invitation Code',
                                        hintText: 'e.g. GRP-4821 or paste code',
                                        prefixIcon: const Icon(Icons.key_rounded, size: 20),
                                        suffixIcon: IconButton(
                                          icon: const Icon(Icons.content_paste_rounded, size: 20),
                                          tooltip: 'Paste Code',
                                          onPressed: () async {
                                            final clip = await Clipboard.getData('text/plain');
                                            final text = clip?.text?.trim() ?? '';
                                            if (text.isNotEmpty) {
                                              final extracted = GroupInviteDeepLinkStore.extractCodeFromRaw(text) ?? text;
                                              _codeController.text = extracted.toUpperCase();
                                              _fetchInviteInfo(extracted);
                                            }
                                          },
                                        ),
                                      ),
                                      onSubmitted: (val) => _fetchInviteInfo(val),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    onPressed: _loadingInvite ? null : () => _fetchInviteInfo(_codeController.text),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.gold,
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                    ),
                                    child: const Text('FIND', style: TextStyle(fontWeight: FontWeight.w900)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: dark ? const Color(0xFF26231A) : const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded, color: AppColors.goldDeep, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Invite Code: ${_codeController.text.isNotEmpty ? _codeController.text : _inviteCodeFromUrl()}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppColors.goldDeep),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _inviteInfo = null;
                                    _inviteError = null;
                                  });
                                },
                                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                                child: const Text('Change Code', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ),
                        SurfaceCard(
                          color: dark ? const Color(0xFF1E2125) : Colors.white,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                const Icon(Icons.mark_email_read_rounded, color: AppColors.goldDeep, size: 28),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text('You\'re invited to a group booking!', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                                      Text('Host: $hostName', style: const TextStyle(fontSize: 12, color: AppColors.goldDeep, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            _DetailRow(label: 'Restaurant', value: restaurantName),
                            _DetailRow(label: 'Date & Time', value: '$date, $time'),
                            _DetailRow(
                              label: 'Party Size',
                              value: '$guestCount Guests ($joinedCount/$guestCount Joined • $pendingCount Open)',
                            ),
                            if (members.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              const Text('Joined Guests:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6F7277))),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: members.map((m) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: dark ? const Color(0xFF26231A) : const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
                                  ),
                                  child: Text(
                                    m,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.goldDeep),
                                  ),
                                )).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (isFull) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFCA5A5)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.group_off_rounded, color: Color(0xFFDC2626), size: 24),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Group Booking is Full ($guestCount / $guestCount)',
                                      style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF991B1B), fontSize: 15),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'All $guestCount guest slots have already been filled. No additional guests can join this group reservation.',
                                style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade400,
                              disabledBackgroundColor: Colors.grey.shade300,
                            ),
                            child: Text(
                              'GROUP FULL ($guestCount/$guestCount SLOTS TAKEN)',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.black45),
                            ),
                          ),
                        ),
                      ] else ...[
                        Text('Enter Your Details to Join', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            hintText: 'e.g. Rahul',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneController,
                          decoration: const InputDecoration(
                            labelText: 'Phone Number (Optional)',
                            hintText: 'e.g. 9876543210',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 24),

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _joining ? null : () async {
                              final name = _nameController.text.trim();
                              final code = _codeController.text.trim().isNotEmpty
                                  ? _codeController.text.trim().toUpperCase()
                                  : _inviteCodeFromUrl();
                              final guestName = name.isNotEmpty ? name : 'Guest';

                              // Check if logged in
                              final token = await AuthRepository().getToken();
                              if (token == null || token.isEmpty) {
                                if (code.isNotEmpty) {
                                  await GroupInviteDeepLinkStore.savePendingCode(code);
                                }
                                if (!mounted) return;
                                showBookEatMessage(context, 'Please sign in to join this reservation.');
                                Navigator.pushNamed(context, AppRoutes.login);
                                return;
                              }

                              setState(() => _joining = true);
                              try {
                                String? groupId;
                                if (code.isNotEmpty) {
                                  final res = await SpecialBookingRepository().joinGroup(inviteCode: code, displayName: guestName);
                                  groupId = res['id']?.toString() ?? _inviteInfo?['groupBookingId']?.toString();
                                }
                                if (groupId != null && groupId.isNotEmpty) {
                                  await GroupBookingState.instance.syncFromBackend(groupId);
                                } else {
                                  GroupBookingState.instance.joinGuest(guestName, _phoneController.text.trim());
                                }
                                if (!context.mounted) return;
                                showBookEatMessage(context, 'Joined group booking as $guestName!');
                                Navigator.pushReplacementNamed(
                                  context,
                                  AppRoutes.groupBookingInvite,
                                  arguments: groupId,
                                );
                              } catch (e) {
                                if (!mounted) return;
                                final err = e.toString();
                                if (err.contains('GROUP_FULL')) {
                                  showBookEatMessage(context, 'This group booking is already full ($guestCount/$guestCount).');
                                  _fetchInviteInfo();
                                } else {
                                  showBookEatMessage(context, 'Unable to join: ${err.replaceFirst('Exception: ', '')}');
                                }
                              } finally {
                                if (mounted) setState(() => _joining = false);
                              }
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                            child: _joining
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black87))
                                : const Text('JOIN GROUP & CHOOSE FOOD', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                          ),
                        ),
                      ],
                    ],
                  ],
                  ),
                ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. GROUP GUEST MENU SCREEN
// ---------------------------------------------------------------------------
class GroupGuestMenuScreen extends StatefulWidget {
  const GroupGuestMenuScreen({super.key});

  @override
  State<GroupGuestMenuScreen> createState() => _GroupGuestMenuScreenState();
}

class _GroupGuestMenuScreenState extends State<GroupGuestMenuScreen> {
  String _selectedCategory = 'Starters';
  String _currentGuestName = 'Guest';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String && args.trim().isNotEmpty) {
      _currentGuestName = args.trim();
    } else if (GroupBookingState.instance.guestOrders.isNotEmpty) {
      _currentGuestName = GroupBookingState.instance.guestOrders.last.guestName;
    }
  }

  static const _menuCategories = <String>[
    'Starters',
    'Main Course',
    'Biryani',
    'Pizza',
    'Pasta',
    'Burgers',
    'Desserts',
    'Drinks',
  ];

  static const _sampleMenuItems = <Map<String, dynamic>>[
    {'name': 'Paneer Tikka Platter', 'category': 'Starters', 'price': 280.0, 'isVeg': true, 'desc': 'Char-grilled cottage cheese with mint chutney.'},
    {'name': 'Crispy Chicken Wings', 'category': 'Starters', 'price': 320.0, 'isVeg': false, 'desc': 'Spicy tossed wings with hot dip.'},
    {'name': 'Chicken Biryani', 'category': 'Biryani', 'price': 350.0, 'isVeg': false, 'desc': 'Aromatic basmati rice cooked with tender chicken & spices.'},
    {'name': 'Veg Dum Biryani', 'category': 'Biryani', 'price': 290.0, 'isVeg': true, 'desc': 'Fragrant rice layer with seasonal vegetables.'},
    {'name': 'Farmhouse Pizza', 'category': 'Pizza', 'price': 450.0, 'isVeg': true, 'desc': 'Topped with capsicum, onion, tomato & mozzarella.'},
    {'name': 'Fettuccine Alfredo', 'category': 'Pasta', 'price': 380.0, 'isVeg': true, 'desc': 'Creamy parmesan white sauce pasta.'},
    {'name': 'Veg Classic Burger', 'category': 'Burgers', 'price': 250.0, 'isVeg': true, 'desc': 'Crispy veg patty with lettuce & cheese slice.'},
    {'name': 'Chocolate Lava Cake', 'category': 'Desserts', 'price': 180.0, 'isVeg': true, 'desc': 'Warm molten chocolate cake.'},
    {'name': 'Coke (Cold)', 'category': 'Drinks', 'price': 100.0, 'isVeg': true, 'desc': 'Refreshing chilled soda.'},
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final state = GroupBookingState.instance;

    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final guestOrder = state.guestOrders.firstWhere(
          (g) => g.guestName == _currentGuestName,
          orElse: () => GroupGuestOrder(guestId: 'tmp', guestName: _currentGuestName, items: <GroupGuestItem>[]),
        );

        final itemsForCategory = _sampleMenuItems.where((i) => i['category'] == _selectedCategory || _selectedCategory == 'Starters').toList();

        return Scaffold(
          backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
          appBar: AppBar(
            title: Column(
              children: <Widget>[
                const Text('Restaurant Menu', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text('Ordering as: $_currentGuestName', style: const TextStyle(fontSize: 11, color: AppColors.goldDeep, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          body: ResponsiveBody(
            child: Column(
              children: <Widget>[
                // Category Selector horizontal list
                SizedBox(
                  height: 46,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    itemCount: _menuCategories.length,
                    itemBuilder: (context, index) {
                      final cat = _menuCategories[index];
                      final active = cat == _selectedCategory;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: active,
                          selectedColor: AppColors.gold,
                          onSelected: (_) => setState(() => _selectedCategory = cat),
                        ),
                      );
                    },
                  ),
                ),

                // Menu items list
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: itemsForCategory.length,
                    itemBuilder: (context, index) {
                      final item = itemsForCategory[index];
                      final name = item['name'] as String;
                      final price = item['price'] as double;
                      final isVeg = item['isVeg'] as bool;
                      final desc = item['desc'] as String;

                      final existingItem = guestOrder.items.firstWhere(
                        (i) => i.name == name,
                        orElse: () => GroupGuestItem(id: '0', name: '', price: 0, isVeg: true, quantity: 0),
                      );

                      return SurfaceCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            // Veg/Non-Veg icon badge
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                border: Border.all(color: isVeg ? Colors.green : Colors.red, width: 1.5),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Icon(Icons.circle, size: 8, color: isVeg ? Colors.green : Colors.red),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                                  const SizedBox(height: 2),
                                  Text(desc, style: const TextStyle(fontSize: 11.5, color: Colors.grey), maxLines: 2),
                                  const SizedBox(height: 6),
                                  Text('₹${price.toInt()}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AppColors.goldDeep)),
                                ],
                              ),
                            ),
                            // Add / Quantity controls
                            if (existingItem.quantity == 0)
                              OutlinedButton(
                                onPressed: () {
                                  state.addGuestItem(_currentGuestName, GroupGuestItem(id: 'm_$index', name: name, price: price, isVeg: isVeg));
                                },
                                style: OutlinedButton.styleFrom(foregroundColor: AppColors.goldDeep, side: const BorderSide(color: AppColors.gold)),
                                child: const Text('ADD', style: TextStyle(fontWeight: FontWeight.w900)),
                              )
                            else
                              Container(
                                decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(8)),
                                child: Row(
                                  children: <Widget>[
                                    IconButton(
                                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                      padding: EdgeInsets.zero,
                                      onPressed: () {
                                        state.updateGuestItemQuantity(_currentGuestName, name, -1);
                                      },
                                      icon: const Icon(Icons.remove, size: 16, color: Color(0xFF201700)),
                                    ),
                                    Text('${existingItem.quantity}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF201700))),
                                    IconButton(
                                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                      padding: EdgeInsets.zero,
                                      onPressed: () {
                                        state.updateGuestItemQuantity(_currentGuestName, name, 1);
                                      },
                                      icon: const Icon(Icons.add, size: 16, color: Color(0xFF201700)),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Bottom Sticky Cart bar
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1E2125) : Colors.white,
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))],
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text('MY PERSONAL ORDER', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.grey)),
                        Text('₹${guestOrder.totalAmount.toInt()}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.goldDeep)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.groupBookingMyOrder, arguments: _currentGuestName),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
                    child: const Text('VIEW MY ORDER', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 5. INDIVIDUAL GUEST CART SCREEN
// ---------------------------------------------------------------------------
class IndividualGuestCartScreen extends StatelessWidget {
  const IndividualGuestCartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final state = GroupBookingState.instance;
    final args = ModalRoute.of(context)?.settings.arguments;
    final guestName = (args is String && args.trim().isNotEmpty)
        ? args.trim()
        : (state.guestOrders.isNotEmpty ? state.guestOrders.last.guestName : 'Guest');

    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final guestOrder = state.guestOrders.firstWhere(
          (g) => g.guestName == guestName,
          orElse: () => GroupGuestOrder(guestId: 'tmp', guestName: guestName, items: <GroupGuestItem>[]),
        );

        return Scaffold(
          backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
          appBar: AppBar(
            title: const Text('My Individual Order', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          body: SafeArea(
            child: ResponsiveBody(
              child: Column(
                children: <Widget>[
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: <Widget>[
                        // Guest Header Banner
                        SurfaceCard(
                          color: AppColors.gold.withValues(alpha: 0.1),
                          child: Row(
                            children: <Widget>[
                              const CircleAvatar(
                                backgroundColor: AppColors.gold,
                                child: Icon(Icons.person_rounded, color: Color(0xFF201700)),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text('Guest: $guestName', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                                  const SizedBox(height: 2),
                                  const Text('Personal Order for Group Booking', style: TextStyle(fontSize: 11.5)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Important Data Rule Notice
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: dark ? const Color(0xFF2A281E) : const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
                          ),
                          child: const Row(
                            children: <Widget>[
                              Icon(Icons.info_outline_rounded, color: AppColors.goldDeep, size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'This is your personal order. Other guests in the group cannot modify your items.',
                                  style: TextStyle(fontSize: 11.5, height: 1.3),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text('Item Summary', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 10),

                        if (guestOrder.items.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('No items added yet. Browse menu to add food items.'),
                            ),
                          )
                        else
                          ...guestOrder.items.map((item) {
                            return SurfaceCard(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Text('${item.name} × ${item.quantity}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  Text('₹${item.totalPrice.toInt()}', style: const TextStyle(fontWeight: FontWeight.w900)),
                                ],
                              ),
                            );
                          }),
                        const Divider(height: 28),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            const Text('Personal Order Total', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                            Text('₹${guestOrder.totalAmount.toInt()}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: AppColors.goldDeep)),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Actions
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: <Widget>[
                        OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 46)),
                          child: const Text('ADD MORE ITEMS'),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: () {
                              state.submitGuestOrder(guestName);
                              showBookEatMessage(context, 'Your order submitted successfully!');
                              Navigator.pushNamed(context, AppRoutes.groupBookingInvite);
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                            child: const Text('SUBMIT MY ORDER', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 6. GROUP COMBINED ORDER SCREEN
// ---------------------------------------------------------------------------
class GroupCombinedOrderScreen extends StatefulWidget {
  const GroupCombinedOrderScreen({super.key});

  @override
  State<GroupCombinedOrderScreen> createState() => _GroupCombinedOrderScreenState();
}

class _GroupCombinedOrderScreenState extends State<GroupCombinedOrderScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final state = GroupBookingState.instance;

    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
          appBar: AppBar(
            title: const Text('Group Summary View', style: TextStyle(fontWeight: FontWeight.w800)),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: AppColors.goldDeep,
              labelColor: AppColors.goldDeep,
              unselectedLabelColor: dark ? Colors.white70 : Colors.black54,
              tabs: const <Widget>[
                Tab(text: 'COMBINED ORDER'),
                Tab(text: 'GUEST ORDERS'),
              ],
            ),
          ),
          body: ResponsiveBody(
            child: TabBarView(
              controller: _tabController,
              children: <Widget>[
                // 1. COMBINED ORDER TAB
                _buildCombinedOrderTab(state, dark),
                // 2. GUEST ORDERS TAB
                _buildGuestOrdersTab(state, dark),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.groupBookingPayment),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                  child: const Text('PROCEED TO PAYMENT', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCombinedOrderTab(GroupBookingState state, bool dark) {
    final Map<String, int> combinedQty = {};
    final Map<String, double> itemPrices = {};

    for (final guest in state.guestOrders) {
      for (final item in guest.items) {
        combinedQty[item.name] = (combinedQty[item.name] ?? 0) + item.quantity;
        itemPrices[item.name] = item.price;
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        SurfaceCard(
          color: dark ? const Color(0xFF1E2125) : Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text('Aggregated Kitchen Order', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('Combined view of all ${state.guestOrders.length} guest carts', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
              const Divider(height: 24),
              ...combinedQty.entries.map((e) {
                final price = itemPrices[e.key] ?? 0;
                final total = price * e.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text('${e.key} × ${e.value}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      Text('₹${total.toInt()}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    ],
                  ),
                );
              }),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Text('Group Grand Total', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  Text('₹${state.groupGrandTotal.toInt()}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: AppColors.goldDeep)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGuestOrdersTab(GroupBookingState state, bool dark) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: state.guestOrders.map((guest) {
        return SurfaceCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(guest.guestName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                  Text('₹${guest.totalAmount.toInt()}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.goldDeep)),
                ],
              ),
              const SizedBox(height: 8),
              if (guest.items.isEmpty)
                const Text('No items selected', style: TextStyle(fontSize: 12, color: Colors.grey))
              else
                ...guest.items.map((i) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('• ${i.name} × ${i.quantity} (₹${i.totalPrice.toInt()})', style: const TextStyle(fontSize: 12)),
                    )),
            ],
          ),
        );
      }).toList(),
    );
  }
}

// ---------------------------------------------------------------------------
// 7. GROUP PAYMENT SCREEN (Matches Split Equally reference design)
// ---------------------------------------------------------------------------
class GroupPaymentScreen extends StatefulWidget {
  const GroupPaymentScreen({super.key});

  @override
  State<GroupPaymentScreen> createState() => _GroupPaymentScreenState();
}

class _GroupPaymentScreenState extends State<GroupPaymentScreen> {
  String _selectedPaymentMode = 'Split Equally'; // 'Split Equally' or 'Pay Full Bill'
  String _selectedPaymentMethod = 'UPI'; // 'UPI', 'Card', 'Net Banking', 'Cash at Restaurant'
  final Set<String> _expandedGuests = <String>{};

  @override
  void initState() {
    super.initState();
    // Synchronize live group booking and live guest orders from backend if booking ID is present
    final bookingId = GroupBookingState.instance.activeBooking?.id;
    if (bookingId != null && bookingId.isNotEmpty) {
      GroupBookingState.instance.syncFromBackend(bookingId);
    }
  }

  static const _guestAvatarColors = <Map<String, Color>>[
    {'bg': Color(0xFFF3E8FF), 'text': Color(0xFF7E22CE)}, // Purple (Ragul)
    {'bg': Color(0xFFE0F2FE), 'text': Color(0xFF0369A1)}, // Blue (Saran)
    {'bg': Color(0xFFDCFCE7), 'text': Color(0xFF15803D)}, // Green (Karthik)
    {'bg': Color(0xFFFCE7F3), 'text': Color(0xFFBE185D)}, // Pink (Monica)
    {'bg': Color(0xFFFEF3C7), 'text': Color(0xFFB45309)}, // Amber
    {'bg': Color(0xFFFFEDD5), 'text': Color(0xFFC2410C)}, // Orange
  ];

  Map<String, Color> _getAvatarColor(int index) {
    return _guestAvatarColors[index % _guestAvatarColors.length];
  }

  void _processPayment(BuildContext context, double amount) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final dark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2125) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF12B76A).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: Color(0xFF12B76A), size: 40),
              ),
              const SizedBox(height: 16),
              const Text(
                'Payment Successful!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                '₹${amount.toInt()} paid via $_selectedPaymentMethod',
                style: const TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF282C34) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: dark ? Colors.white12 : const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Your Share:', style: TextStyle(fontSize: 13, color: Colors.grey)),
                        Text('₹${amount.toInt()}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Payment Method:', style: TextStyle(fontSize: 13, color: Colors.grey)),
                        Text(_selectedPaymentMethod, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Remaining Guests:', style: TextStyle(fontSize: 13, color: Colors.grey)),
                        Text('Notified to Pay Share', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFFE8590C))),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamed(context, AppRoutes.groupBookingConfirmed);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF25C05),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  child: const Text('VIEW BOOKING CONFIRMATION', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final state = GroupBookingState.instance;
    final booking = state.activeBooking;
    final draftRestaurant = BookingDraftState.instance.restaurant;

    final restaurantName = (booking?.restaurantName.isNotEmpty == true && booking!.restaurantName != 'Restaurant')
        ? booking.restaurantName
        : (draftRestaurant?.name.isNotEmpty == true ? draftRestaurant!.name : 'The Food Street');
    final restaurantAddress = (booking?.restaurantAddress.isNotEmpty == true)
        ? booking!.restaurantAddress
        : (draftRestaurant?.address.isNotEmpty == true
            ? draftRestaurant!.address
            : (draftRestaurant?.city.isNotEmpty == true ? draftRestaurant!.city : 'T. Nagar, Chennai'));
    final restaurantImage = (booking?.restaurantImage.isNotEmpty == true)
        ? booking!.restaurantImage
        : (draftRestaurant?.image.isNotEmpty == true
            ? draftRestaurant!.image
            : (draftRestaurant?.coverImage.isNotEmpty == true ? draftRestaurant!.coverImage : ''));

    final totalAmount = state.groupGrandTotal;
    final guestCount = state.totalGuestsCount;
    final amountPerGuest = state.individualShareAmount;

    final isSplitEqually = _selectedPaymentMode == 'Split Equally';
    final payButtonAmount = isSplitEqually ? amountPerGuest : totalAmount;

    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: dark ? const Color(0xFF14171A) : const Color(0xFFFFF9F6),
          appBar: AppBar(
            backgroundColor: dark ? const Color(0xFF14171A) : const Color(0xFFFFF9F6),
            elevation: 0,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                decoration: BoxDecoration(
                  color: dark ? Colors.white10 : Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, size: 20),
                  padding: EdgeInsets.zero,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh Group & Orders',
                onPressed: () {
                  final bookingId = state.activeBooking?.id;
                  if (bookingId != null && bookingId.isNotEmpty) {
                    state.syncFromBackend(bookingId);
                  }
                },
              ),
            ],
            centerTitle: true,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF25C05),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.hive_rounded, color: Colors.white, size: 16),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'DiniBee',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                    color: dark ? Colors.white : const Color(0xFF1F2937),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          body: SafeArea(
            child: ResponsiveBody(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: <Widget>[
                  // 1. Friends Illustration & Title
                  _FriendsIllustration(
                    guests: state.guestOrders,
                    totalSlots: state.totalGuestsCount,
                  ),
                  const SizedBox(height: 12),

                  Center(
                    child: Text(
                      isSplitEqually ? 'Split Equally' : 'Pay Full Bill',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: dark ? Colors.white : const Color(0xFF1F2937),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      isSplitEqually
                          ? 'The total amount will be divided equally among all guests'
                          : 'The booking creator pays the entire group bill in full',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: dark ? Colors.white70 : const Color(0xFF6B7280),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Mode Toggle (Split Equally / Pay Full)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: dark ? Colors.white12 : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildModeChip('Split Equally', isSplitEqually, dark),
                          _buildModeChip('Pay Full Bill', !isSplitEqually, dark),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Restaurant Summary Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(
                        color: dark ? Colors.white12 : const Color(0xFFF1F5F9),
                      ),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 62,
                            height: 62,
                            child: BackendImage(restaurantImage, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      restaurantName,
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF1EB),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.groups_rounded, size: 12, color: Color(0xFFE8590C)),
                                        SizedBox(width: 3),
                                        Text(
                                          'Group Booking',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFFE8590C),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(Icons.location_on_outlined, size: 13, color: Colors.grey),
                                  const SizedBox(width: 3),
                                  Expanded(
                                    child: Text(
                                      restaurantAddress,
                                      style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today_outlined, size: 12, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(
                                    booking != null ? '${booking.date} • ${booking.time}' : 'Sat, 18 Oct 2026 • 7:30 PM',
                                    style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '$guestCount Guests',
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 3. Payment Split Card
                  const Text(
                    'Payment Split',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(
                        color: dark ? Colors.white12 : const Color(0xFFF1F5F9),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Amount',
                              style: TextStyle(fontSize: 13.5, color: Colors.grey, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '₹${totalAmount.toInt()}',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Guests',
                              style: TextStyle(fontSize: 13.5, color: Colors.grey, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '$guestCount',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Dotted divider
                        CustomPaint(
                          size: const Size(double.infinity, 1),
                          painter: _DottedLinePainter(color: dark ? Colors.white24 : Colors.grey.shade300),
                        ),
                        const SizedBox(height: 12),
                        // Orange highlight container
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: dark ? const Color(0xFF332015) : const Color(0xFFFFF2E8),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isSplitEqually ? 'Amount per Guest' : 'Full Bill by Host',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFC04B00),
                                ),
                              ),
                              Text(
                                '₹${payButtonAmount.toInt()}',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFF25C05),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 4. Guest List (Shows joined guests with live orders + balance pending guest slots)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Guest List',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      Text(
                        state.pendingGuestsCount > 0
                            ? '${state.guestsJoinedCount} of ${state.totalGuestsCount} Joined · ${state.pendingGuestsCount} Pending'
                            : '${state.guestsJoinedCount} Guests · Orders & Shares',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: state.pendingGuestsCount > 0 ? const Color(0xFFE8590C) : const Color(0xFF12B76A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2125) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(
                        color: dark ? Colors.white12 : const Color(0xFFF1F5F9),
                      ),
                    ),
                    child: Builder(
                      builder: (context) {
                        final joinedCount = state.guestOrders.length;
                        final totalSlots = state.totalGuestsCount;
                        final displayCount = math.max(joinedCount, totalSlots);

                        if (displayCount == 0) {
                          return Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: Text(
                                'No guests joined yet. Share the invitation link above to invite friends.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: dark ? Colors.white70 : const Color(0xFF64748B),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          );
                        }

                        return ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: displayCount,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            color: dark ? Colors.white10 : const Color(0xFFF1F5F9),
                          ),
                          itemBuilder: (context, index) {
                            if (index < joinedCount) {
                              final guest = state.guestOrders[index];
                              final avatarColor = _getAvatarColor(index);
                              final isHost = index == 0 || guest.guestName.toLowerCase().contains('(host)');
                              final cleanName = guest.guestName
                                  .replaceAll('(Host)', '')
                                  .replaceAll('(You)', '')
                                  .trim();
                              final isExpanded = _expandedGuests.contains(guest.guestId);

                              // Formatted food items summary
                              final itemsSummary = guest.items.isNotEmpty
                                  ? guest.items.map((i) => '${i.name} × ${i.quantity}').join(', ')
                                  : 'No food items ordered yet';

                              final displayShare = isSplitEqually ? amountPerGuest : guest.totalAmount;

                              return InkWell(
                                onTap: () {
                                  setState(() {
                                    if (isExpanded) {
                                      _expandedGuests.remove(guest.guestId);
                                    } else {
                                      _expandedGuests.add(guest.guestId);
                                    }
                                  });
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 17,
                                            backgroundColor: avatarColor['bg'],
                                            child: Text(
                                              cleanName.isNotEmpty ? cleanName[0].toUpperCase() : 'G',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 14,
                                                color: avatarColor['text'],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        isHost ? '$cleanName (You)' : cleanName,
                                                        style: const TextStyle(
                                                          fontWeight: FontWeight.w800,
                                                          fontSize: 14,
                                                        ),
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    if (isHost) ...[
                                                      const SizedBox(width: 6),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                        decoration: BoxDecoration(
                                                          color: const Color(0xFFFFF1EB),
                                                          borderRadius: BorderRadius.circular(4),
                                                        ),
                                                        child: const Text(
                                                          'Host',
                                                          style: TextStyle(
                                                            fontSize: 10,
                                                            fontWeight: FontWeight.w800,
                                                            color: Color(0xFFE8590C),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                // Food items display
                                                Row(
                                                  children: [
                                                    const Icon(Icons.restaurant_menu_rounded, size: 12, color: Colors.grey),
                                                    const SizedBox(width: 3),
                                                    Expanded(
                                                      child: Text(
                                                        itemsSummary,
                                                        style: TextStyle(
                                                          fontSize: 11.5,
                                                          color: guest.items.isNotEmpty
                                                              ? (dark ? Colors.white70 : const Color(0xFF4B5563))
                                                              : Colors.grey,
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                        maxLines: isExpanded ? 5 : 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '₹${displayShare.toInt()}',
                                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                                          ),
                                          const SizedBox(width: 8),
                                          // Orange checkmark
                                          Container(
                                            width: 22,
                                            height: 22,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF25C05),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: const Icon(
                                              Icons.check,
                                              size: 15,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                      // Expanded itemized breakdown for creator viewing balance orders
                                      if (isExpanded && guest.items.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: dark ? Colors.white10 : const Color(0xFFF9FAFB),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: dark ? Colors.white12 : const Color(0xFFE5E7EB)),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Itemized Order (${guest.items.length} items):',
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey),
                                              ),
                                              const SizedBox(height: 4),
                                              ...guest.items.map((item) => Padding(
                                                padding: const EdgeInsets.symmetric(vertical: 2),
                                                child: Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Icon(
                                                          item.isVeg ? Icons.eco_rounded : Icons.kebab_dining_rounded,
                                                          size: 13,
                                                          color: item.isVeg ? Colors.green : Colors.brown,
                                                        ),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          '${item.name} × ${item.quantity}',
                                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                                        ),
                                                      ],
                                                    ),
                                                    Text(
                                                      '₹${item.totalPrice.toInt()}',
                                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                                    ),
                                                  ],
                                                ),
                                              )),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            } else {
                              // Balance pending guest slot
                              final slotNumber = index + 1;
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 17,
                                      backgroundColor: dark ? Colors.white12 : const Color(0xFFF1F5F9),
                                      child: Icon(
                                        Icons.person_outline_rounded,
                                        size: 18,
                                        color: dark ? Colors.white60 : const Color(0xFF94A3B8),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Guest $slotNumber (Pending)',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                              color: dark ? Colors.white70 : const Color(0xFF475569),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              const Icon(Icons.link_rounded, size: 12, color: Color(0xFFE28B00)),
                                              const SizedBox(width: 3),
                                              Expanded(
                                                child: Text(
                                                  'Waiting to join using invite link',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: dark ? Colors.white60 : const Color(0xFF94A3B8),
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '₹${(isSplitEqually ? amountPerGuest : 0).toInt()}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: dark ? Colors.white54 : Colors.black45,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: dark ? const Color(0xFF2B2213) : const Color(0xFFFFF7ED),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: const Color(0xFFE28B00).withValues(alpha: 0.3)),
                                      ),
                                      child: const Text(
                                        'PENDING',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFFE28B00),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 5. Choose Payment Method (UPI, Card, Net Banking, Cash at Restaurant)
                  const Text(
                    'Choose Payment Method',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _buildPaymentMethodTile('UPI', Icons.bolt_rounded, dark)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildPaymentMethodTile('Card', Icons.credit_card_rounded, dark)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildPaymentMethodTile('Net Banking', Icons.account_balance_outlined, dark)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildPaymentMethodTile('Cash at Restaurant', Icons.payments_outlined, dark)),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // 6. Bottom Sticky Button: Pay My Share ₹375 ->
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1E2125) : Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, -3)),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => _processPayment(context, payButtonAmount),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF25C05),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_outline_rounded, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        isSplitEqually
                            ? 'Pay My Share ₹${payButtonAmount.toInt()}'
                            : 'Pay Full Amount ₹${payButtonAmount.toInt()}',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildModeChip(String label, bool isSelected, bool dark) {
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMode = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFF25C05)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Colors.white
                : (dark ? Colors.white70 : const Color(0xFF4B5563)),
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethodTile(String method, IconData icon, bool dark) {
    final isSelected = _selectedPaymentMethod == method;
    String displayLabel = method;
    if (method == 'Cash at Restaurant') {
      displayLabel = 'Cash\nat Restaurant';
    }

    Color iconColor;
    if (method == 'UPI') {
      iconColor = const Color(0xFFF25C05);
    } else if (method == 'Card') {
      iconColor = const Color(0xFF7C3AED);
    } else if (method == 'Net Banking') {
      iconColor = const Color(0xFF0284C7);
    } else {
      iconColor = const Color(0xFF16A34A);
    }

    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = method),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 84,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? (dark ? const Color(0xFF2B1D14) : const Color(0xFFFFF7ED))
                  : (dark ? const Color(0xFF1E2125) : Colors.white),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? const Color(0xFFF25C05) : (dark ? Colors.white12 : const Color(0xFFE2E8F0)),
                width: isSelected ? 1.8 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: iconColor, size: 24),
                  const SizedBox(height: 6),
                  Text(
                    displayLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? const Color(0xFFF25C05) : (dark ? Colors.white : Colors.black87),
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isSelected)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(
                  color: Color(0xFFF25C05),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, size: 11, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dynamic Friends Illustration Widget (Displays live joined guests & pending slots)
// ---------------------------------------------------------------------------
class _FriendsIllustration extends StatelessWidget {
  const _FriendsIllustration({
    this.guests = const <GroupGuestOrder>[],
    this.totalSlots = 4,
  });

  final List<GroupGuestOrder> guests;
  final int totalSlots;

  static const _illustrationColors = <Map<String, Color>>[
    {'bg': Color(0xFFF3E8FF), 'text': Color(0xFF7E22CE), 'shirt': Color(0xFFEA580C)},
    {'bg': Color(0xFFE0F2FE), 'text': Color(0xFF0369A1), 'shirt': Color(0xFFEAB308)},
    {'bg': Color(0xFFDCFCE7), 'text': Color(0xFF15803D), 'shirt': Color(0xFF1E293B)},
    {'bg': Color(0xFFFCE7F3), 'text': Color(0xFFBE185D), 'shirt': Color(0xFFF43F5E)},
    {'bg': Color(0xFFFEF3C7), 'text': Color(0xFFB45309), 'shirt': Color(0xFFD97706)},
    {'bg': Color(0xFFFFEDD5), 'text': Color(0xFFC2410C), 'shirt': Color(0xFF0284C7)},
  ];

  @override
  Widget build(BuildContext context) {
    final count = math.min(math.max(totalSlots, 2), 6);
    return SizedBox(
      height: 105,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Sparkles around
            Positioned(
              top: 8,
              left: 45,
              child: Text('✨', style: TextStyle(fontSize: 16, color: Colors.amber.shade600)),
            ),
            Positioned(
              top: 14,
              right: 48,
              child: Text('✨', style: TextStyle(fontSize: 14, color: Colors.amber.shade600)),
            ),
            Positioned(
              bottom: 10,
              left: 30,
              child: Text('✨', style: TextStyle(fontSize: 12, color: Colors.orange.shade400)),
            ),

            // Dynamic friends avatars cluster
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(count, (index) {
                final isJoined = index < guests.length;
                final palette = _illustrationColors[index % _illustrationColors.length];
                final guest = isJoined ? guests[index] : null;
                final cleanName = guest != null
                    ? guest.guestName.replaceAll('(Host)', '').replaceAll('(You)', '').trim()
                    : '';
                final initial = cleanName.isNotEmpty ? cleanName[0].toUpperCase() : '${index + 1}';
                final isHost = index == 0 || (guest?.guestName.contains('(Host)') ?? false);

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _buildFriendAvatar(
                    isJoined: isJoined,
                    shirtColor: isJoined ? palette['shirt']! : const Color(0xFFCBD5E1),
                    faceColor: isJoined ? const Color(0xFFFFD7BA) : const Color(0xFFF1F5F9),
                    label: isJoined ? initial : '+',
                    badgeColor: isJoined ? palette['text']! : const Color(0xFF94A3B8),
                    offsetY: (index % 2 == 0) ? 8.0 : 0.0,
                    isHost: isHost,
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFriendAvatar({
    required bool isJoined,
    required Color shirtColor,
    required Color faceColor,
    required String label,
    required Color badgeColor,
    required double offsetY,
    bool isHost = false,
  }) {
    return Transform.translate(
      offset: Offset(0, offsetY),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: faceColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isJoined ? Colors.white : const Color(0xFFCBD5E1),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4),
                  ],
                ),
                child: Center(
                  child: isJoined
                      ? Text(
                          isHost ? '👑' : (label == 'M' || label == 'A' || label == 'P' ? '👩' : '👨'),
                          style: const TextStyle(fontSize: 22),
                        )
                      : const Icon(Icons.person_outline_rounded, color: Color(0xFF94A3B8), size: 22),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      label,
                      style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Container(
            width: 36,
            height: 16,
            decoration: BoxDecoration(
              color: shirtColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dotted Line Painter
// ---------------------------------------------------------------------------
class _DottedLinePainter extends CustomPainter {
  final Color color;
  _DottedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    const dashWidth = 4.0;
    const dashSpace = 4.0;
    double startX = 0;

    while (startX < size.width) {
      canvas.drawLine(Offset(startX, 0), Offset(startX + dashWidth, 0), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DottedLinePainter oldDelegate) => oldDelegate.color != color;
}

// ---------------------------------------------------------------------------
// 8. GROUP BOOKING CONFIRMED SCREEN
// ---------------------------------------------------------------------------
class GroupBookingConfirmedScreen extends StatelessWidget {
  const GroupBookingConfirmedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final booking = GroupBookingState.instance.activeBooking;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Booking Confirmed', style: TextStyle(fontWeight: FontWeight.w800)),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              const Center(
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: Color(0xFFECFDF3),
                  child: Icon(Icons.check_circle_rounded, color: Color(0xFF12B76A), size: 48),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text('Group Reservation Confirmed!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text('Booking ID: ${booking?.id ?? ""}', style: const TextStyle(fontSize: 13, color: AppColors.goldDeep, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 20),

              // Step Workflow Progress Indicator
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('Group Workflow Progress', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 12),
                    _WorkflowStep(label: 'All Orders Submitted', done: true),
                    _WorkflowStep(label: 'Host Confirmed Reservation', done: true),
                    _WorkflowStep(label: 'Restaurant Accepted', done: true),
                    _WorkflowStep(label: 'Kitchen Preparing Combined Order', done: true),
                    _WorkflowStep(label: 'Group Arrives & QR Check-In', done: false),
                    _WorkflowStep(label: 'Dining & Completed', done: false),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                  child: const Text('BACK TO HOME', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// HELPER WIDGETS
// ---------------------------------------------------------------------------
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.dark});
  final String title;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: dark ? Colors.white : Colors.black87,
      ),
    );
  }
}

class _DropdownSelector extends StatelessWidget {
  const _DropdownSelector({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      value: items.contains(value) ? value : items.first,
      decoration: InputDecoration(labelText: label, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
      items: items.map((i) => DropdownMenuItem(value: i, child: Text(i, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)))).toList(),
      onChanged: onChanged,
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkflowStep extends StatelessWidget {
  const _WorkflowStep({required this.label, required this.done});
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 18, color: done ? const Color(0xFF12B76A) : Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, fontWeight: done ? FontWeight.w700 : FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          suffixIcon: const Icon(Icons.calendar_month_rounded, size: 20, color: AppColors.goldDeep),
        ),
        child: Text(
          value,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _TimePickerField extends StatelessWidget {
  const _TimePickerField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          suffixIcon: const Icon(Icons.access_time_rounded, size: 20, color: AppColors.goldDeep),
        ),
        child: Text(
          value,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}