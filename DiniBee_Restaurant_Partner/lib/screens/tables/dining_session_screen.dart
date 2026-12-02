import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/dine_in_sync_bridge.dart';
import 'table_cleaning_detail_screen.dart';

class DiningSessionScreen extends StatefulWidget {
  const DiningSessionScreen({
    required this.tableId,
    this.customerName = 'Rahul',
    this.guestCount = 2,
    this.checkInTimeStr = '7:18 PM',
    this.billAmount = 860,
    super.key,
  });

  final String tableId;
  final String customerName;
  final int guestCount;
  final String checkInTimeStr;
  final int billAmount;

  @override
  State<DiningSessionScreen> createState() => _DiningSessionScreenState();
}

class _DiningSessionScreenState extends State<DiningSessionScreen> {
  Timer? _timer;
  late DateTime _sessionStartTime;

  @override
  void initState() {
    super.initState();
    _sessionStartTime = DateTime.now().subtract(const Duration(hours: 1, minutes: 24, seconds: 36));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _formattedLiveDuration {
    final diff = DateTime.now().difference(_sessionStartTime);
    final hours = diff.inHours.toString().padLeft(2, '0');
    final minutes = (diff.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (diff.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  void _endSession() {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text('End Dining Session?'),
          content: Text(
            'This will complete the dining session for Table ${widget.tableId} (${widget.customerName}) and change table status to CLEANING.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD32F2F),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogCtx);
                // Update DineInSyncBridge
                DineInSyncBridge.instance.setTableStatus(widget.tableId, 'CLEANING');
                final booking = DineInSyncBridge.instance.allBookings.firstWhere(
                  (b) => b.tableNumber == widget.tableId || b.customerName.contains(widget.customerName),
                  orElse: () => DineInSyncBridge.instance.allBookings.first,
                );
                booking.tableStatus = 'CLEANING';
                booking.bookingStatus = 'COMPLETED';
                booking.checkOutTime = DateTime.now();

                // Navigate to Cleaning Screen (Screen 7)
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => TableCleaningDetailScreen(
                      tableId: widget.tableId,
                      customerName: widget.customerName,
                      completedAtStr: TimeOfDay.now().format(context),
                    ),
                  ),
                );
              },
              child: const Text('End Session'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? const Color(0xFF121318) : const Color(0xFFF7F7FA),
      appBar: AppBar(
        backgroundColor: dark ? const Color(0xFF1A1B22) : Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Dining Session',
          style: TextStyle(
            fontFamily: 'RestaurantSans',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  // Main Info Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E1F28) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: dark ? 0.3 : 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Customer Profile Header
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: const Color(0xFFE8A000).withValues(alpha: 0.15),
                              child: const Icon(
                                Icons.person_rounded,
                                size: 32,
                                color: Color(0xFFE8A000),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.customerName,
                                    style: TextStyle(
                                      fontFamily: 'RestaurantSans',
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: dark ? Colors.white : const Color(0xFF1A1B22),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${widget.tableId} · ${widget.guestCount} Guests',
                                    style: TextStyle(
                                      fontFamily: 'RestaurantSans',
                                      fontSize: 13.5,
                                      color: dark ? Colors.white60 : const Color(0xFF757575),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const Divider(height: 1),
                        const SizedBox(height: 16),

                        // Check-In Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Check-In',
                              style: TextStyle(
                                fontFamily: 'RestaurantSans',
                                fontSize: 14,
                                color: dark ? Colors.white60 : const Color(0xFF616161),
                              ),
                            ),
                            Text(
                              widget.checkInTimeStr,
                              style: TextStyle(
                                fontFamily: 'RestaurantSans',
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: dark ? Colors.white : const Color(0xFF1A1B22),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Duration Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Duration',
                              style: TextStyle(
                                fontFamily: 'RestaurantSans',
                                fontSize: 14,
                                color: dark ? Colors.white60 : const Color(0xFF616161),
                              ),
                            ),
                            Text(
                              _formattedLiveDuration,
                              style: TextStyle(
                                fontFamily: 'RestaurantSans',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: dark ? Colors.white : const Color(0xFF1A1B22),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Status Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Status',
                              style: TextStyle(
                                fontFamily: 'RestaurantSans',
                                fontSize: 14,
                                color: dark ? Colors.white60 : const Color(0xFF616161),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle_rounded, size: 14, color: Color(0xFF2E7D32)),
                                  SizedBox(width: 4),
                                  Text(
                                    'Dining',
                                    style: TextStyle(
                                      fontFamily: 'RestaurantSans',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF2E7D32),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Option List Cards
                  _buildOptionCard(
                    context: context,
                    dark: dark,
                    icon: Icons.ramen_dining_outlined,
                    label: 'View Orders',
                    trailingWidget: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.chevron_right_rounded, size: 18, color: Colors.grey),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: dark ? const Color(0xFF2A2C36) : const Color(0xFFF0F0F5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            '3',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1B22),
                            ),
                          ),
                        ),
                      ],
                    ),
                    onTap: () {
                      _showOrdersSheet(context);
                    },
                  ),
                  const SizedBox(height: 12),

                  _buildOptionCard(
                    context: context,
                    dark: dark,
                    icon: Icons.receipt_long_outlined,
                    label: 'Current Bill',
                    trailingWidget: Text(
                      '₹${widget.billAmount}',
                      style: TextStyle(
                        fontFamily: 'RestaurantSans',
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: dark ? Colors.white : const Color(0xFF1A1B22),
                      ),
                    ),
                    onTap: () {
                      _showBillSheet(context);
                    },
                  ),
                  const SizedBox(height: 12),

                  _buildOptionCard(
                    context: context,
                    dark: dark,
                    icon: Icons.person_outline_rounded,
                    label: 'Customer Details',
                    trailingWidget: const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey),
                    onTap: () {
                      _showCustomerSheet(context);
                    },
                  ),
                  const SizedBox(height: 32),

                  // End Session Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _endSession,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFD32F2F),
                        side: const BorderSide(color: Color(0xFFEF5350), width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'End Session (Admin)',
                        style: TextStyle(
                          fontFamily: 'RestaurantSans',
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFD32F2F),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required bool dark,
    required IconData icon,
    required String label,
    required Widget trailingWidget,
    required VoidCallback onTap,
  }) {
    final bgColor = dark ? const Color(0xFF1E1F28) : Colors.white;
    final borderColor = dark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFEDEDF4);

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Icon(icon, color: dark ? Colors.white70 : const Color(0xFF424242), size: 22),
        title: Text(
          label,
          style: TextStyle(
            fontFamily: 'RestaurantSans',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: dark ? Colors.white : const Color(0xFF1A1B22),
          ),
        ),
        trailing: trailingWidget,
      ),
    );
  }

  void _showOrdersSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Orders for Table ${widget.tableId}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              const ListTile(
                dense: true,
                title: Text('1x Butter Chicken', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Served at 7:30 PM'),
                trailing: Text('₹380', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              const ListTile(
                dense: true,
                title: Text('2x Garlic Naan', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Served at 7:32 PM'),
                trailing: Text('₹120', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              const ListTile(
                dense: true,
                title: Text('2x Mango Lassi', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Served at 7:45 PM'),
                trailing: Text('₹260', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showBillSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Bill Summary (${widget.tableId})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Food Subtotal'), Text('₹760')]),
              const SizedBox(height: 8),
              const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('GST & Taxes (5%)'), Text('₹70')]),
              const SizedBox(height: 8),
              const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Service Charge'), Text('₹30')]),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Payable', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  Text('₹${widget.billAmount}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFFE8A000))),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCustomerSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.customerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('Phone: +91 98765 43210', style: TextStyle(fontSize: 14, color: Colors.grey)),
              const SizedBox(height: 6),
              const Text('Member Status: Gold Tier (+84 Points earned)', style: TextStyle(fontSize: 14, color: Color(0xFFE8A000), fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE8A000), foregroundColor: Colors.black),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      },
    );
  }
}
