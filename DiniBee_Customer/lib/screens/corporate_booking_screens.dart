import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../core/payment/razorpay_checkout.dart';
import '../data/models.dart';
import '../data/models/corporate_booking_model.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/corporate_negotiation_repository.dart';
import '../data/repositories/discovery_repository.dart';
import '../data/repositories/payment_repository.dart';
import '../widgets/common_widgets.dart';

// ============================================================================
// 1. CREATE CORPORATE BOOKING SCREEN
// ============================================================================
class CreateCorporateBookingScreen extends StatefulWidget {
  const CreateCorporateBookingScreen({
    this.preselectedRestaurantId,
    this.preselectedRestaurantName,
    super.key,
  });

  final String? preselectedRestaurantId;
  final String? preselectedRestaurantName;

  @override
  State<CreateCorporateBookingScreen> createState() => _CreateCorporateBookingScreenState();
}

class _CreateCorporateBookingScreenState extends State<CreateCorporateBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = CorporateNegotiationRepository();

  bool _submitting = false;
  List<Restaurant> _availableRestaurants = [];

  String? _selectedRestaurantId;
  String? _selectedRestaurantName;

  final _companyNameController = TextEditingController();
  final _contactPersonController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _budgetController = TextEditingController();
  final _requirementsController = TextEditingController();

  String _eventType = 'TEAM_LUNCH';
  final List<String> _eventTypes = [
    'TEAM_LUNCH',
    'CLIENT_DINNER',
    'ANNUAL_GALA',
    'PRODUCT_LAUNCH',
    'EXECUTIVE_MEETING',
    'CELEBRATION_PARTY',
    'CONFERENCE_CATERING',
  ];

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 2));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 13, minute: 0);
  int _guestCount = 20;

  @override
  void initState() {
    super.initState();
    _selectedRestaurantId = widget.preselectedRestaurantId;
    _selectedRestaurantName = widget.preselectedRestaurantName;

    final draftRestaurant = BookingDraftState.instance.restaurant;
    if (_selectedRestaurantId == null && draftRestaurant != null) {
      _selectedRestaurantId = draftRestaurant.id;
      _selectedRestaurantName = draftRestaurant.name;
    }

    _loadUserIdentity();
    if (_selectedRestaurantId == null) {
      _loadRestaurants();
    }
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _contactPersonController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _budgetController.dispose();
    _requirementsController.dispose();
    super.dispose();
  }

  Future<void> _loadUserIdentity() async {
    final profile = await AuthRepository().getProfile() ?? await AuthRepository().getCachedUserProfile();
    if (!mounted || profile == null) return;

    final first = (profile['firstName'] ?? '').toString().trim();
    final last = (profile['lastName'] ?? '').toString().trim();
    final email = (profile['email'] ?? '').toString().trim();
    final phone = (profile['phoneNumber'] ?? '').toString().trim();

    setState(() {
      if (_contactPersonController.text.isEmpty && (first.isNotEmpty || last.isNotEmpty)) {
        _contactPersonController.text = '$first $last'.trim();
      }
      if (_emailController.text.isEmpty && email.isNotEmpty) {
        _emailController.text = email;
      }
      if (_phoneController.text.isEmpty && phone.isNotEmpty) {
        _phoneController.text = phone;
      }
    });
  }

  Future<void> _loadRestaurants() async {
    try {
      final list = await DiscoveryRepository().getRestaurants();
      if (mounted) {
        setState(() {
          _availableRestaurants = list;
          if (_availableRestaurants.isNotEmpty && _selectedRestaurantId == null) {
            _selectedRestaurantId = _availableRestaurants.first.id;
            _selectedRestaurantName = _availableRestaurants.first.name;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  String _formatDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final suffix = t.hour >= 12 ? 'PM' : 'AM';
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$hour:${t.minute.toString().padLeft(2, '0')} $suffix';
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRestaurantId == null || _selectedRestaurantId!.isEmpty) {
      if (BookingDraftState.instance.restaurant != null) {
        _selectedRestaurantId = BookingDraftState.instance.restaurant!.id;
        _selectedRestaurantName = BookingDraftState.instance.restaurant!.name;
      } else if (_availableRestaurants.isNotEmpty) {
        _selectedRestaurantId = _availableRestaurants.first.id;
        _selectedRestaurantName = _availableRestaurants.first.name;
      }
    }
    if (_selectedRestaurantId == null || _selectedRestaurantId!.isEmpty) {
      showBookEatMessage(context, 'Please select a restaurant');
      return;
    }

    setState(() => _submitting = true);

    try {
      final dateStr = '${_selectedDate.year.toString().padLeft(4, '0')}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
      final timeStr = '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}:00';
      final budget = double.tryParse(_budgetController.text.trim()) ?? 0.0;

      final body = {
        'restaurantId': _selectedRestaurantId,
        'companyName': _companyNameController.text.trim(),
        'contactPerson': _contactPersonController.text.trim(),
        'contactEmail': _emailController.text.trim(),
        'contactPhone': _phoneController.text.trim(),
        'eventType': _eventType,
        'eventDate': dateStr,
        'startTime': timeStr,
        'guestCount': _guestCount,
        'estimatedBudget': budget,
        'additionalRequirements': _requirementsController.text.trim().isEmpty ? null : _requirementsController.text.trim(),
      };

      final result = await _repo.createBookingRequest(body);

      if (!mounted) return;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: AppColors.success, size: 26),
              SizedBox(width: 8),
              Text('Request Submitted!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Booking Reference: ${result.bookingNumber}', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                'Your corporate event request has been sent to ${_selectedRestaurantName ?? 'the restaurant'}.\n\nYou will receive a notification as soon as the restaurant sends you a detailed quotation with customized menu and pricing.',
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.myBookings,
                  (route) => route.isFirst,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.goldDeep,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('View My Bookings'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        showBookEatMessage(context, 'Failed to submit request: $e');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Corporate Booking', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.myBookings);
            },
            icon: const Icon(Icons.list_alt_rounded, size: 18, color: AppColors.goldDeep),
            label: const Text('My Bookings', style: TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.w700, fontSize: 12)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Intro Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: dark ? AppColors.darkCard : const Color(0xFFFFF9EE),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.goldDeep.withValues(alpha: 0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.business_center_rounded, color: AppColors.goldDeep, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Direct Corporate Dining & Events', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                        SizedBox(height: 2),
                        Text(
                          'Submit your requirements directly to the restaurant. They will prepare a tailored quotation with menu options and pricing.',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Company & Contact Information
            _buildSectionHeader('Company & Contact Details', Icons.business_rounded),
            TextFormField(
              controller: _companyNameController,
              decoration: InputDecoration(
                labelText: 'Company Name *',
                hintText: 'e.g. Acme Technologies India Pvt Ltd',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Company name is required' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _contactPersonController,
              decoration: InputDecoration(
                labelText: 'Contact Person Name *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Contact person name is required' : null,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Mobile Number *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Work Email *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Event Parameters
            _buildSectionHeader('Event Parameters', Icons.event_available_rounded),
            DropdownButtonFormField<String>(
              value: _eventType,
              decoration: InputDecoration(
                labelText: 'Event Type',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              items: _eventTypes.map((t) {
                return DropdownMenuItem(
                  value: t,
                  child: Text(t.replaceAll('_', ' ')),
                );
              }).toList(),
              onChanged: (v) => setState(() => _eventType = v ?? 'TEAM_LUNCH'),
            ),
            const SizedBox(height: 10),

            // Date & Time Selectors
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Event Date *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        suffixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
                      ),
                      child: Text(_formatDate(_selectedDate), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: _pickTime,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Start Time *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        suffixIcon: const Icon(Icons.schedule_rounded, size: 18),
                      ),
                      child: Text(_formatTimeOfDay(_selectedTime), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Guest Count Stepper
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: dark ? AppColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: dark ? AppColors.darkBorder : Colors.grey.shade300),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Expected Guests', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                        onPressed: _guestCount > 2 ? () => setState(() => _guestCount -= 5) : null,
                      ),
                      Text('$_guestCount guests', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        onPressed: () => setState(() => _guestCount += 5),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Budget & Requirements
            TextFormField(
              controller: _budgetController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Estimated Budget (₹) (Optional)',
                hintText: 'e.g. 50000',
                prefixText: '₹ ',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _requirementsController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Additional Requirements',
                hintText: 'e.g. Projector needed, Buffet setup, Stage area, Jain food options, Separate cocktails area',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),

            const SizedBox(height: 24),

            // Submit Button
            ElevatedButton(
              onPressed: _submitting ? null : _submitRequest,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.goldDeep,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _submitting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Submit Corporate Booking Request', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.goldDeep),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        ],
      ),
    );
  }
}



// ============================================================================
// 2. MY CORPORATE BOOKINGS SCREEN
// ============================================================================
class MyCorporateBookingsScreen extends StatefulWidget {
  const MyCorporateBookingsScreen({super.key});

  @override
  State<MyCorporateBookingsScreen> createState() => _MyCorporateBookingsScreenState();
}

class _MyCorporateBookingsScreenState extends State<MyCorporateBookingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _repo = CorporateNegotiationRepository();

  bool _loading = true;
  List<CustomerCorporateBooking> _bookings = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadBookings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadBookings() async {
    setState(() => _loading = true);
    try {
      final list = await _repo.listBookings();
      if (mounted) {
        setState(() {
          _bookings = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<CustomerCorporateBooking> _filtered(int tabIndex) {
    switch (tabIndex) {
      case 0: // All
        return _bookings;
      case 1: // Quoted (Awaiting customer action)
        return _bookings.where((b) => b.status.toUpperCase() == 'QUOTED').toList();
      case 2: // Confirmed
        return _bookings.where((b) => ['CONFIRMED', 'SEATED', 'COMPLETED'].contains(b.status.toUpperCase())).toList();
      case 3: // Revisions Requested
        return _bookings.where((b) => b.status.toUpperCase() == 'CHANGES_REQUESTED').toList();
      case 4: // Pending Request
        return _bookings.where((b) => b.status.toUpperCase() == 'REQUESTED').toList();
      default:
        return _bookings;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'REQUESTED':
        return const Color(0xFFFF8A00);
      case 'QUOTED':
        return const Color(0xFF2864FF);
      case 'CHANGES_REQUESTED':
        return const Color(0xFFE65100);
      case 'CONFIRMED':
        return const Color(0xFF23A33B);
      case 'SEATED':
        return const Color(0xFF8A43E6);
      case 'COMPLETED':
        return const Color(0xFF0D9488);
      case 'REJECTED':
      case 'CANCELLED':
        return const Color(0xFFFF3038);
      default:
        return const Color(0xFF6B7280);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Corporate Bookings', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadBookings,
            tooltip: 'Refresh',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.goldDeep,
          unselectedLabelColor: dark ? Colors.white60 : Colors.black54,
          indicatorColor: AppColors.goldDeep,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Quoted (Action Required)'),
            Tab(text: 'Confirmed'),
            Tab(text: 'Revisions Pending'),
            Tab(text: 'Awaiting Quote'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateCorporateBookingScreen()),
          );
        },
        backgroundColor: AppColors.goldDeep,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('New Request', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
      ),
      body: _loading && _bookings.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: List.generate(5, (index) {
                final list = _filtered(index);
                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.business_center_outlined, size: 54, color: dark ? Colors.white24 : Colors.black26),
                          const SizedBox(height: 12),
                          const Text('No Corporate Bookings Found', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          const SizedBox(height: 6),
                          const Text(
                            'Corporate dining and party requests will appear here once submitted.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _loadBookings,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _buildBookingCard(list[i], dark),
                  ),
                );
              }),
            ),
    );
  }

  Widget _buildBookingCard(CustomerCorporateBooking item, bool dark) {
    final statusColor = _getStatusColor(item.status);
    final isQuoted = item.status.toUpperCase() == 'QUOTED';

    return Container(
      decoration: BoxDecoration(
        color: dark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isQuoted ? AppColors.goldDeep : (dark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
          width: isQuoted ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CorporateQuotationDetailsScreen(bookingId: item.id),
              ),
            );
            _loadBookings();
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.restaurantName.isNotEmpty ? item.restaurantName : 'Restaurant',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Ref: ${item.bookingNumber} · ${item.companyName}',
                            style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        item.status.replaceAll('_', ' '),
                        style: TextStyle(color: statusColor, fontWeight: FontWeight.w700, fontSize: 11),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),

                Row(
                  children: [
                    _buildMeta('Event Date', item.eventDate),
                    _buildMeta('Time', item.startTime),
                    _buildMeta('Guests', '${item.guestCount}'),
                    _buildMeta(
                      'Quote',
                      item.currentQuotation != null ? '₹${item.currentQuotation!.totalAmount.toInt()}' : 'Pending',
                      highlight: item.currentQuotation != null,
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (isQuoted) ...[
                      ElevatedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CorporateQuotationDetailsScreen(bookingId: item.id),
                            ),
                          );
                          _loadBookings();
                        },
                        icon: const Icon(Icons.assignment_turned_in_rounded, size: 16),
                        label: const Text('Review Quotation', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.goldDeep,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ] else ...[
                      OutlinedButton(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CorporateQuotationDetailsScreen(bookingId: item.id),
                            ),
                          );
                          _loadBookings();
                        },
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text('View Details', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMeta(String label, String value, {bool highlight = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black45)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: highlight ? AppColors.goldDeep : null,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}



// ============================================================================
// 3. CORPORATE QUOTATION & DETAILS SCREEN
// ============================================================================
class CorporateQuotationDetailsScreen extends StatefulWidget {
  const CorporateQuotationDetailsScreen({required this.bookingId, super.key});

  final String bookingId;

  @override
  State<CorporateQuotationDetailsScreen> createState() => _CorporateQuotationDetailsScreenState();
}

class _CorporateQuotationDetailsScreenState extends State<CorporateQuotationDetailsScreen> {
  final _repo = CorporateNegotiationRepository();
  CustomerCorporateBooking? _booking;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    PaymentRepository().resolveLiveRazorpayKey();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await _repo.getBooking(widget.bookingId);
      if (mounted) {
        setState(() {
          _booking = res;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _requestChangesDialog() async {
    final controller = TextEditingController();
    final notes = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request Quotation Changes', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Specify changes you need (e.g. adjust menu items, headcount, per-person budget, or extra requirements):',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Enter change request notes...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(ctx, controller.text.trim());
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.goldDeep, foregroundColor: Colors.white),
            child: const Text('Send to Restaurant'),
          ),
        ],
      ),
    );

    if (notes != null && notes.isNotEmpty) {
      try {
        await _repo.requestChanges(widget.bookingId, notes);
        showBookEatMessage(context, 'Change request sent to restaurant.');
        _fetch();
      } catch (e) {
        showBookEatMessage(context, 'Failed to request changes: $e');
      }
    }
  }

  Future<void> _rejectQuotationDialog() async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Decline Quotation', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Please provide a reason for declining this quotation:', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'e.g. Budget mismatch, date conflict, etc.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(ctx, controller.text.trim());
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Confirm Decline'),
          ),
        ],
      ),
    );

    if (reason != null && reason.isNotEmpty) {
      try {
        await _repo.rejectQuotation(widget.bookingId, reason);
        showBookEatMessage(context, 'Quotation declined.');
        _fetch();
      } catch (e) {
        showBookEatMessage(context, 'Failed to decline quotation: $e');
      }
    }
  }

  Future<void> _acceptAndPayAdvance(CustomerQuotation quote) async {
    final paid = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _CorporateAdvancePaymentSheet(
        bookingId: widget.bookingId,
        bookingNumber: _booking?.bookingNumber ?? 'CRP',
        restaurantName: _booking?.restaurantName ?? 'Restaurant',
        quote: quote,
        repo: _repo,
      ),
    );

    if (paid == true) {
      _fetch();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Corporate Booking')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Corporate Booking')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(_error ?? 'Booking details not found'),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _fetch, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final b = _booking!;
    final isQuoted = b.status.toUpperCase() == 'QUOTED';
    final isConfirmed = ['CONFIRMED', 'SEATED', 'COMPLETED'].contains(b.status.toUpperCase());
    final isChangesRequested = b.status.toUpperCase() == 'CHANGES_REQUESTED';

    return Scaffold(
      appBar: AppBar(
        title: Text(b.restaurantName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _fetch),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Booking Header Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: dark ? AppColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(b.companyName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.goldDeep.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        b.status.replaceAll('_', ' '),
                        style: const TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.w800, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Booking Ref: ${b.bookingNumber}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
                _buildInfoLine('Event Type', b.eventType.replaceAll('_', ' ')),
                _buildInfoLine('Date & Time', '${b.eventDate} at ${b.startTime}'),
                _buildInfoLine('Guest Count', '${b.guestCount} guests'),
                if (b.additionalRequirements != null && b.additionalRequirements!.isNotEmpty)
                  _buildInfoLine('Requirements', b.additionalRequirements!),
              ],
            ),
          ),

          // If Customer requested changes banner
          if (isChangesRequested) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFEDD5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.hourglass_top_rounded, color: Color(0xFFC2410C), size: 20),
                      SizedBox(width: 8),
                      Text('Quotation Revision in Progress', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF9A3412))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'You requested: "${b.changeRequestNotes ?? ''}". The restaurant has been notified and is preparing an updated quotation.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF7C2D12)),
                  ),
                ],
              ),
            ),
          ],

          // If Confirmed banner
          if (isConfirmed && b.status != 'COMPLETED') ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 22),
                      SizedBox(width: 8),
                      Text('Booking Confirmed', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF065F46))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Advance Paid: ₹${b.advancePaidAmount.toInt()}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF047857))),
                  if (b.paymentReference != null)
                    Text('Payment Ref: ${b.paymentReference}', style: const TextStyle(fontSize: 11, color: Color(0xFF065F46))),
                ],
              ),
            ),
          ],

          if (b.status == 'COMPLETED') ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 22),
                      SizedBox(width: 8),
                      Text('Corporate Event Completed', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF065F46))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('This dining event with ${b.restaurantName} has concluded. Thank you for dining with DiniBee!', style: const TextStyle(fontSize: 12, color: Color(0xFF065F46))),
                  if (b.advancePaidAmount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Advance Paid: ₹${b.advancePaidAmount.toInt()}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF047857))),
                    ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Quotation Section
          if (b.currentQuotation != null) ...[
            _buildQuotationCard(b.currentQuotation!, dark),
            if (isQuoted) ...[
              const SizedBox(height: 20),
              // Accept & Pay Advance Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _acceptAndPayAdvance(b.currentQuotation!),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
                  label: Text(
                    'Accept & Pay (₹${b.currentQuotation!.totalAmount.toInt()})',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.goldDeep,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _requestChangesDialog,
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: const Text('Request Changes', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _rejectQuotationDialog,
                      icon: const Icon(Icons.close_rounded, size: 18, color: Colors.red),
                      label: const Text('Decline Quote', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: Colors.red)),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                    ),
                  ),
                ],
              ),
            ],
          ] else ...[
            if (b.status == 'COMPLETED')
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: dark ? AppColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 44, color: Color(0xFF059669)),
                    const SizedBox(height: 12),
                    const Text('Corporate Dining Completed', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    const SizedBox(height: 6),
                    Text(
                      'This corporate dining event with ${b.restaurantName} has concluded. Thank you for dining with DiniBee!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: dark ? AppColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: dark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.hourglass_empty_rounded, size: 40, color: AppColors.goldDeep),
                    SizedBox(height: 12),
                    Text('Awaiting Restaurant Quotation', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    SizedBox(height: 6),
                    Text(
                      'The restaurant partner will review your guest count and requirements and prepare a custom quotation.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
          ],

          // Version History if multiple versions exist
          if (b.quotationHistory.length > 1) ...[
            const SizedBox(height: 20),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Quotation History (${b.quotationHistory.length} versions)', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
              children: b.quotationHistory.map((q) {
                return ListTile(
                  dense: true,
                  title: Text('Version ${q.versionNumber} (${q.status})', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('Total: ₹${q.totalAmount.toInt()}'),
                  trailing: q.id == b.currentQuotation?.id ? const Text('Current', style: TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.bold, fontSize: 11)) : null,
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildInfoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5, color: Colors.black54)),
          Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildQuotationCard(CustomerQuotation q, bool dark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: dark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Quotation Details (v${q.versionNumber})', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              Text(
                'Status: ${q.status}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.goldDeep),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),

          if (q.items.isNotEmpty) ...[
            const Text('Menu & Services Included:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            ...q.items.map((it) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Text('${it.quantity}x ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      Expanded(child: Text(it.itemName, style: const TextStyle(fontSize: 12))),
                      Text('₹${it.totalPrice.toInt()}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    ],
                  ),
                )),
            const Divider(height: 16),
          ],

          _buildPriceRow('Items Subtotal', '₹${q.subtotal.toInt()}'),
          if (q.perPersonPrice > 0)
            _buildPriceRow('Per Head Rate', '₹${q.perPersonPrice.toInt()}/person'),
          _buildPriceRow('Taxes (${q.taxPercent}%)', '₹${q.taxAmount.toInt()}'),
          if (q.additionalCharges > 0)
            _buildPriceRow('Additional Charges', '₹${q.additionalCharges.toInt()}'),
          if (q.discountAmount > 0)
            _buildPriceRow('Discount', '-₹${q.discountAmount.toInt()}', isDiscount: true),

          const Divider(height: 16),
          _buildPriceRow('Total Quotation Amount', '₹${q.totalAmount.toInt()}', isBold: true, highlight: true),

          if (q.termsAndConditions != null && q.termsAndConditions!.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Terms & Conditions:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 4),
            Text(q.termsAndConditions!, style: const TextStyle(fontSize: 11, color: Colors.black54, height: 1.3)),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, String value, {bool isBold = false, bool isDiscount = false, bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 14 : 12.5,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.w500,
              color: isDiscount ? Colors.green : (isBold ? null : Colors.black54),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 15 : 12.5,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
              color: isDiscount ? Colors.green : (highlight ? AppColors.goldDeep : null),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 4. ADVANCE PAYMENT GATEWAY CONNECT SHEET (Matches Takeaway / Razorpay UI)
// ============================================================================
enum _PaymentStage { selectMethod, processing, success }

class _CorporateAdvancePaymentSheet extends StatefulWidget {
  const _CorporateAdvancePaymentSheet({
    required this.bookingId,
    required this.bookingNumber,
    required this.restaurantName,
    required this.quote,
    required this.repo,
  });

  final String bookingId;
  final String bookingNumber;
  final String restaurantName;
  final CustomerQuotation quote;
  final CorporateNegotiationRepository repo;

  @override
  State<_CorporateAdvancePaymentSheet> createState() => _CorporateAdvancePaymentSheetState();
}

class _CorporateAdvancePaymentSheetState extends State<_CorporateAdvancePaymentSheet> {
  _PaymentStage _stage = _PaymentStage.selectMethod;
  String _selectedPaymentMethod = 'upi';
  String _selectedMethodName = 'UPI';
  String _txnRef = '';
  String _statusMessage = 'Connecting to payment gateway...';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    PaymentRepository().resolveLiveRazorpayKey();
  }

  Future<void> _startPayment(bool dark) async {
    setState(() {
      _loading = true;
      _stage = _PaymentStage.processing;
      _statusMessage = _selectedPaymentMethod == 'cash'
          ? 'Confirming corporate booking reservation...'
          : 'Connecting to Razorpay gateway...';
    });

    String txnRef = 'RZP-${widget.bookingNumber}-${DateTime.now().millisecondsSinceEpoch}';
    String methodName = switch (_selectedPaymentMethod) {
      'upi' => 'UPI (Google Pay / PhonePe)',
      'card' => 'Credit / Debit Card (Razorpay)',
      'netbanking' => 'Net Banking (Razorpay)',
      'cash' => 'Pay at Restaurant',
      _ => 'Razorpay Online',
    };

    if (_selectedPaymentMethod != 'cash') {
      try {
        setState(() => _statusMessage = 'Opening Razorpay payment gateway...');

        String publicKey = '';
        String orderId = '';
        try {
          final order = await widget.repo.createPaymentOrder(widget.bookingId);
          publicKey = (order['publicKey'] ?? '').toString().trim();
          orderId = (order['orderId'] ?? '').toString().trim();
        } catch (e) {
          debugPrint('Notice: server payment-order endpoint unavailable, resolving live Razorpay key: $e');
        }

        if (publicKey.isEmpty || publicKey.startsWith('rzp_test_')) {
          try {
            final liveKey = await PaymentRepository().resolveLiveRazorpayKey();
            if (liveKey != null && liveKey.trim().isNotEmpty) {
              publicKey = liveKey.trim();
            }
          } catch (e) {
            debugPrint('Notice: unable to auto-resolve live Razorpay key: $e');
          }
        }

        final res = await openRazorpayCheckout(
          key: publicKey,
          orderId: orderId,
          amount: widget.quote.totalAmount,
          description: 'Corporate Booking Payment (${widget.bookingNumber})',
        );

        txnRef = res.paymentId.isNotEmpty ? res.paymentId : txnRef;

        setState(() => _statusMessage = 'Confirming payment with server...');
        await widget.repo.acceptAndPayAdvance(
          widget.bookingId,
          paymentReference: txnRef,
          amount: widget.quote.totalAmount,
          gatewayPaymentId: res.paymentId.isNotEmpty ? res.paymentId : null,
          signature: res.signature.isNotEmpty ? res.signature : null,
          orderId: orderId.isNotEmpty ? orderId : null,
        );

        if (!mounted) return;
        setState(() {
          _txnRef = txnRef;
          _selectedMethodName = methodName;
          _loading = false;
          _stage = _PaymentStage.success;
        });
      } catch (err) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _stage = _PaymentStage.selectMethod;
        });
        if (err.toString().toLowerCase().contains('cancel')) {
          showBookEatMessage(context, 'Payment cancelled.');
        } else {
          showBookEatMessage(context, 'Unable to complete payment: $err');
        }
        return;
      }
    } else {
      txnRef = 'CASH/DIRECT/${widget.bookingNumber}';
      try {
        setState(() => _statusMessage = 'Confirming reservation with server...');
        await widget.repo.acceptAndPayAdvance(
          widget.bookingId,
          paymentReference: txnRef,
          amount: widget.quote.totalAmount,
        );

        if (!mounted) return;
        setState(() {
          _txnRef = txnRef;
          _selectedMethodName = methodName;
          _loading = false;
          _stage = _PaymentStage.success;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _stage = _PaymentStage.selectMethod;
        });
        showBookEatMessage(context, 'Unable to confirm reservation: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: BoxDecoration(
        color: dark ? AppColors.darkCard : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pull Handle
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),

              switch (_stage) {
                _PaymentStage.selectMethod => _buildSelectMethodView(dark),
                _PaymentStage.processing => _buildProcessingView(dark),
                _PaymentStage.success => _buildSuccessView(dark),
              },
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentOptionTile({
    required String id,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool dark,
    String? badgeText,
  }) {
    final isSelected = _selectedPaymentMethod == id;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedPaymentMethod = id);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? (dark ? const Color(0xFF2B2312) : const Color(0xFFFFF9EE))
              : (dark ? const Color(0xFF181B1F) : const Color(0xFFF9FAFB)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.goldDeep
                : (dark ? Colors.white12 : AppColors.warmGrayBorder),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: dark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF027A48),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badgeText,
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: dark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: isSelected ? AppColors.goldDeep : (dark ? Colors.white38 : Colors.black26),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectMethodView(bool dark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Select Payment Method',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: dark ? Colors.white : Colors.black87,
              ),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF252115) : const Color(0xFFFFFDF5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.goldDeep.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Amount to Pay:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: dark ? Colors.white70 : Colors.black87,
                ),
              ),
              Text(
                '₹${widget.quote.totalAmount.toInt()}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  color: AppColors.goldDeep,
                ),
              ),
            ],
          ),
        ),

        // 1. UPI [SECURE]
        _buildPaymentOptionTile(
          id: 'upi',
          title: 'UPI',
          subtitle: 'Google Pay, PhonePe, Paytm and other UPI apps',
          icon: Icons.qr_code_scanner_rounded,
          iconColor: const Color(0xFF027A48),
          dark: dark,
          badgeText: 'SECURE',
        ),

        // 2. Credit / Debit Card
        _buildPaymentOptionTile(
          id: 'card',
          title: 'Credit / Debit Card',
          subtitle: 'Pay securely with card via Razorpay',
          icon: Icons.credit_card_rounded,
          iconColor: const Color(0xFF2563EB),
          dark: dark,
        ),

        // 3. Net Banking
        _buildPaymentOptionTile(
          id: 'netbanking',
          title: 'Net Banking',
          subtitle: 'Pay securely from your bank via Razorpay',
          icon: Icons.account_balance_rounded,
          iconColor: const Color(0xFF7C3AED),
          dark: dark,
        ),

        // 4. Pay at Restaurant
        _buildPaymentOptionTile(
          id: 'cash',
          title: 'Cash / Pay at Restaurant',
          subtitle: 'Pay directly at restaurant',
          icon: Icons.payments_rounded,
          iconColor: const Color(0xFFD97706),
          dark: dark,
        ),

        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _loading ? null : () => _startPayment(dark),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.goldDeep,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _loading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(
                    _selectedPaymentMethod == 'cash'
                        ? 'Confirm (Pay at Restaurant)'
                        : 'Pay ₹${widget.quote.totalAmount.toInt()} via Razorpay',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildProcessingView(bool dark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.goldDeep, strokeWidth: 3),
          const SizedBox(height: 24),
          Text(
            _statusMessage,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Please do not close or refresh this screen.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView(bool dark) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 40),
        ),
        const SizedBox(height: 14),
        const Text(
          'Payment Verified!',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        const SizedBox(height: 4),
        const Text(
          'Corporate Booking Confirmed',
          style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1F2228) : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: dark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
          ),
          child: Column(
            children: [
              _buildSuccessRow('Booking Reference', widget.bookingNumber),
              const SizedBox(height: 6),
              _buildSuccessRow('Restaurant', widget.restaurantName),
              const SizedBox(height: 6),
              _buildSuccessRow('Payment Method', _selectedMethodName),
              const SizedBox(height: 6),
              _buildSuccessRow('Transaction Ref', _txnRef),
              const SizedBox(height: 6),
              _buildSuccessRow('Total Amount Paid', '₹${widget.quote.totalAmount.toInt()}', isBold: true),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, true),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context, true);
                  Navigator.pushNamedAndRemoveUntil(context, AppRoutes.myBookings, (route) => route.isFirst);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.goldDeep,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('View My Bookings', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSuccessRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        Flexible(
          child: Text(
            value,
            style: TextStyle(fontSize: 12.5, fontWeight: isBold ? FontWeight.w900 : FontWeight.w700),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
