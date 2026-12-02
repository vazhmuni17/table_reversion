import 'package:flutter/material.dart';
import 'dart:math' as math;

import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../widgets/common_widgets.dart';

class SeatSelectionScreen extends StatefulWidget {
  const SeatSelectionScreen({super.key});

  @override
  State<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  int _selectedCategoryIndex = 1; // Default to 4 Seater
  int _selectedTableNumber = 6;   // Default Table 6 (Gold)
  bool _isIndoor = true;

  // Floor plan tables definition (12 tables matching reference model)
  final List<_TableItem> _indoorTables = const <_TableItem>[
    _TableItem(id: 1, name: '1', seats: 6, isRound: false, status: _TableStatus.available),
    _TableItem(id: 2, name: '2', seats: 6, isRound: false, status: _TableStatus.available),
    _TableItem(id: 3, name: '3', seats: 6, isRound: false, status: _TableStatus.occupied),
    _TableItem(id: 4, name: '4', seats: 6, isRound: false, status: _TableStatus.available),
    _TableItem(id: 5, name: '5', seats: 4, isRound: false, status: _TableStatus.available),
    _TableItem(id: 6, name: '6', seats: 4, isRound: false, status: _TableStatus.selected),
    _TableItem(id: 7, name: '7', seats: 4, isRound: false, status: _TableStatus.available),
    _TableItem(id: 8, name: '8', seats: 6, isRound: false, status: _TableStatus.occupied),
    _TableItem(id: 9, name: '9', seats: 6, isRound: false, status: _TableStatus.available),
    _TableItem(id: 10, name: '10', seats: 6, isRound: false, status: _TableStatus.unavailable),
    _TableItem(id: 11, name: '11', seats: 6, isRound: false, status: _TableStatus.available),
    _TableItem(id: 12, name: '12', seats: 6, isRound: false, status: _TableStatus.occupied),
  ];

  final _categories = const <_SeatCategoryData>[
    _SeatCategoryData(
      title: '2 Seater',
      subtitle: 'Perfect for Couples • Cosy corner tables',
      total: '10',
      booked: '7',
      free: '3',
      bookedPercent: 0.70,
      maxGuests: 'Max 2 guests',
      availabilityText: '3 available',
      isAvailable: true,
    ),
    _SeatCategoryData(
      title: '4 Seater',
      subtitle: 'Family & Friends • Standard dining tables',
      total: '15',
      booked: '9',
      free: '6',
      bookedPercent: 0.60,
      maxGuests: 'Max 4 guests',
      availabilityText: '6 available',
      isAvailable: true,
    ),
    _SeatCategoryData(
      title: '6 Seater',
      subtitle: 'Extended Family • Large group tables',
      total: '12',
      booked: '8',
      free: '4',
      bookedPercent: 0.67,
      maxGuests: 'Max 6 guests',
      availabilityText: '4 available',
      isAvailable: true,
    ),
    _SeatCategoryData(
      title: '8 Seater',
      subtitle: 'Corporate Meetings • Private dining available',
      badgeText: 'Almost Full',
      badgeColor: Color(0xFFFFFAEB),
      badgeTextColor: Color(0xFFB54708),
      total: '5',
      booked: '4',
      free: '1',
      bookedPercent: 0.80,
      maxGuests: 'Max 8 guests',
      availabilityText: 'Only 1 left!',
      isAvailable: true,
    ),
    _SeatCategoryData(
      title: '10+ Seater',
      subtitle: 'Large Events & Parties • Banquet hall section',
      badgeText: 'Full',
      badgeColor: Color(0xFFFEF3F2),
      badgeTextColor: Color(0xFFB42318),
      total: '3',
      booked: '3',
      free: '0',
      bookedPercent: 1.0,
      maxGuests: 'Max 10 guests',
      availabilityText: 'Wait ~45 min',
      isAvailable: false,
    ),
  ];

  void _showLegendSheet() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: dark ? const Color(0xFF1E2125) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    'Table Status Legend',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: dark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const _LegendItem(color: Color(0xFF2E7D32), label: 'Available', desc: 'Ready for instant booking'),
              const SizedBox(height: 12),
              const _LegendItem(color: AppColors.gold, label: 'Selected', desc: 'Currently selected by you'),
              const SizedBox(height: 12),
              const _LegendItem(color: Color(0xFFDC2626), label: 'Occupied / Reserved', desc: 'Booked by another guest'),
              const SizedBox(height: 12),
              const _LegendItem(color: Color(0xFF4B5563), label: 'Unavailable / VIP', desc: 'Reserved or out of service'),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selectedCat = _categories[_selectedCategoryIndex];

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : const Color(0xFFF8F9FC),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Select Seat Type & Table',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: dark ? Colors.white : Colors.black87),
            ),
            Text(
              'Nazhirya Restaurant • Table $_selectedTableNumber Selected',
              style: TextStyle(fontSize: 12, color: dark ? Colors.white60 : Colors.black54),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton.icon(
            onPressed: _showLegendSheet,
            icon: const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.goldDeep),
            label: const Text(
              'Legend',
              style: TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            children: <Widget>[
              // 4-Step Stepper Progress Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2125) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Row(
                  children: <Widget>[
                    _StepCircle(number: '1', label: 'Seat', active: true),
                    _StepLine(),
                    _StepCircle(number: '2', label: 'Details', active: false),
                    _StepLine(),
                    _StepCircle(number: '3', label: 'Pre-Order', active: false),
                    _StepLine(),
                    _StepCircle(number: '4', label: 'Review', active: false),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Indoor / Outdoor Filter Bar + View Legend Button
              Row(
                children: <Widget>[
                  // Indoor Pill Tab
                  InkWell(
                    onTap: () => setState(() => _isIndoor = true),
                    borderRadius: BorderRadius.circular(20),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: _isIndoor
                            ? (dark ? const Color(0xFF2B2312) : const Color(0xFFFFF9E6))
                            : (dark ? const Color(0xFF1E2125) : Colors.white),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _isIndoor ? AppColors.gold : (dark ? Colors.white24 : AppColors.warmGrayBorder),
                          width: _isIndoor ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.home_outlined,
                            size: 16,
                            color: _isIndoor ? AppColors.goldDeep : (dark ? Colors.white60 : Colors.black54),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Indoor',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _isIndoor ? AppColors.goldDeep : (dark ? Colors.white70 : Colors.black87),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Outdoor Pill Tab
                  InkWell(
                    onTap: () => setState(() => _isIndoor = false),
                    borderRadius: BorderRadius.circular(20),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: !_isIndoor
                            ? (dark ? const Color(0xFF2B2312) : const Color(0xFFFFF9E6))
                            : (dark ? const Color(0xFF1E2125) : Colors.white),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: !_isIndoor ? AppColors.gold : (dark ? Colors.white24 : AppColors.warmGrayBorder),
                          width: !_isIndoor ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 16,
                            color: !_isIndoor ? AppColors.goldDeep : (dark ? Colors.white60 : Colors.black54),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Outdoor',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: !_isIndoor ? AppColors.goldDeep : (dark ? Colors.white70 : Colors.black87),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(),

                  // View Legend Button
                  InkWell(
                    onTap: _showLegendSheet,
                    child: const Row(
                      children: <Widget>[
                        Icon(Icons.toc_rounded, size: 16, color: AppColors.goldDeep),
                        SizedBox(width: 4),
                        Text(
                          'View legend',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.goldDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Interactive 2D Restaurant Floor Plan Card Model
              _FloorPlanMapCard(
                selectedTableNumber: _selectedTableNumber,
                tables: _indoorTables,
                onTableTap: (table) {
                  if (table.status == _TableStatus.occupied) {
                    showBookEatMessage(context, 'Table ${table.name} is currently reserved by another guest.');
                  } else if (table.status == _TableStatus.unavailable) {
                    showBookEatMessage(context, 'Table ${table.name} is unavailable.');
                  } else {
                    setState(() {
                      _selectedTableNumber = table.id;
                      if (table.seats <= 2) {
                        _selectedCategoryIndex = 0;
                      } else if (table.seats <= 4) {
                        _selectedCategoryIndex = 1;
                      } else if (table.seats <= 6) {
                        _selectedCategoryIndex = 2;
                      } else {
                        _selectedCategoryIndex = 3;
                      }
                    });
                    showBookEatMessage(context, 'Table ${table.name} selected!');
                  }
                },
              ),

              const SizedBox(height: 20),

              // Section Title
              Text(
                'Seating Categories',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: dark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose the seating category that suits your group best.',
                style: TextStyle(fontSize: 12.5, color: dark ? Colors.white70 : Colors.black54),
              ),

              const SizedBox(height: 14),

              // Seat Category Cards
              ...List.generate(_categories.length, (index) {
                final cat = _categories[index];
                final isSelected = index == _selectedCategoryIndex;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: InkWell(
                    onTap: () {
                      if (cat.isAvailable) {
                        setState(() => _selectedCategoryIndex = index);
                      } else {
                        Navigator.pushNamed(context, AppRoutes.waitlist);
                      }
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? (dark ? const Color(0xFF2A2414) : const Color(0xFFFFFDF5))
                            : (dark ? const Color(0xFF1E2125) : Colors.white),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? AppColors.gold : const Color(0xFFEAECF0),
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: isSelected
                                ? AppColors.gold.withValues(alpha: 0.18)
                                : Colors.black.withValues(alpha: 0.03),
                            blurRadius: isSelected ? 10 : 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.airline_seat_recline_normal_rounded,
                                color: isSelected ? AppColors.goldDeep : (dark ? Colors.white60 : Colors.black54),
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      cat.title,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: isSelected ? AppColors.goldDeep : (dark ? Colors.white : Colors.black87),
                                      ),
                                    ),
                                    Text(
                                      cat.subtitle,
                                      style: TextStyle(fontSize: 12, color: dark ? Colors.white60 : Colors.black54),
                                    ),
                                  ],
                                ),
                              ),
                              if (cat.badgeText != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: dark ? cat.badgeTextColor!.withValues(alpha: 0.15) : cat.badgeColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    cat.badgeText!,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: cat.badgeTextColor,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Total / Booked / Free Stats
                          Row(
                            children: <Widget>[
                              Expanded(child: _MiniStat(label: 'Total', value: cat.total, color: dark ? const Color(0xFF2A2D32) : const Color(0xFFF9FAFB), textColor: dark ? Colors.white : Colors.black87)),
                              const SizedBox(width: 8),
                              Expanded(child: _MiniStat(label: 'Booked', value: cat.booked, color: dark ? const Color(0xFF2D1B1B) : const Color(0xFFFEF3F2), textColor: const Color(0xFFD92D20))),
                              const SizedBox(width: 8),
                              Expanded(child: _MiniStat(label: 'Free', value: cat.free, color: dark ? const Color(0xFF13261C) : const Color(0xFFECFDF3), textColor: const Color(0xFF12B76A))),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Progress Bar
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: cat.bookedPercent,
                              minHeight: 6,
                              backgroundColor: const Color(0xFF12B76A),
                              color: const Color(0xFFD92D20),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  cat.maxGuests,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(Icons.circle, size: 8, color: cat.isAvailable ? const Color(0xFF12B76A) : const Color(0xFFD92D20)),
                              const SizedBox(width: 4),
                              Text(
                                cat.availabilityText,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: cat.isAvailable ? const Color(0xFF12B76A) : const Color(0xFFD92D20),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Select / Join Waitlist Action Button
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: OutlinedButton(
                              onPressed: () {
                                if (cat.isAvailable) {
                                  setState(() => _selectedCategoryIndex = index);
                                } else {
                                  Navigator.pushNamed(context, AppRoutes.waitlist);
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: isSelected ? AppColors.goldDeep : (cat.isAvailable ? (dark ? AppColors.gold : const Color(0xFF3F405E)) : const Color(0xFFD0D5DD)),
                                  width: isSelected ? 2 : 1.2,
                                ),
                                backgroundColor: isSelected ? AppColors.gold.withValues(alpha: 0.12) : Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                cat.isAvailable ? (isSelected ? 'Selected' : 'Select Seat') : 'Join Waitlist',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected ? AppColors.goldDeep : (cat.isAvailable ? (dark ? AppColors.gold : const Color(0xFF3F405E)) : const Color(0xFF667085)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),

          // Bottom Sticky Action Bar -> Navigates to /booking/date-time
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1E2125) : Colors.white,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'Table $_selectedTableNumber • ${selectedCat.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w900,
                              color: dark ? Colors.white : Colors.black87,
                            ),
                          ),
                          Text(
                            selectedCat.availabilityText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF12B76A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.bookingDateTime),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: const Color(0xFF1E1500),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Proceed to Time >', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 2D RESTAURANT FLOOR PLAN MAP CARD WIDGET
// ==========================================
class _FloorPlanMapCard extends StatelessWidget {
  const _FloorPlanMapCard({
    required this.selectedTableNumber,
    required this.tables,
    required this.onTableTap,
  });

  final int selectedTableNumber;
  final List<_TableItem> tables;
  final ValueChanged<_TableItem> onTableTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF16181B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: dark ? AppColors.gold.withValues(alpha: 0.25) : AppColors.warmGrayBorder, width: 1.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: AspectRatio(
        aspectRatio: 1.15,
        child: Container(
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2125) : const Color(0xFFFAF7F2),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: dark ? const Color(0xFF4A4D52) : const Color(0xFF4A4A4A), width: 3),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              // ENTRANCE Box Badge on Left Edge
              Positioned(
                left: -3,
                top: 130,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(6)),
                    border: Border.all(color: const Color(0xFF4A4A4A), width: 1.5),
                    boxShadow: <BoxShadow>[
                      BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text('ENTRANCE', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: Colors.black)),
                      SizedBox(width: 2),
                      Icon(Icons.arrow_right_rounded, size: 12, color: Colors.black),
                    ],
                  ),
                ),
              ),

              // Planter Greenery Box (Top Left Corner)
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  width: 32,
                  height: 52,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF13261C) : const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF81C784)),
                  ),
                  child: const Center(
                    child: Icon(Icons.park_rounded, color: Color(0xFF2E7D32), size: 24),
                  ),
                ),
              ),

              // Planter Greenery Box (Bottom Left Corner)
              Positioned(
                left: 8,
                bottom: 8,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF13261C) : const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF81C784)),
                  ),
                  child: const Center(
                    child: Icon(Icons.eco_rounded, color: Color(0xFF2E7D32), size: 20),
                  ),
                ),
              ),

              // Long Planter Divider Box (Bottom Middle)
              Positioned(
                left: 56,
                right: 56,
                bottom: 76,
                child: Container(
                  height: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF13261C) : const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF81C784)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: <Widget>[
                      Icon(Icons.grass_rounded, color: Color(0xFF2E7D32), size: 14),
                      Icon(Icons.grass_rounded, color: Color(0xFF2E7D32), size: 14),
                      Icon(Icons.grass_rounded, color: Color(0xFF2E7D32), size: 14),
                      Icon(Icons.grass_rounded, color: Color(0xFF2E7D32), size: 14),
                    ],
                  ),
                ),
              ),

              // Inner Wall Lines
              Positioned(
                top: 0,
                left: 175,
                child: Container(width: 3, height: 42, color: const Color(0xFF4A4A4A)),
              ),
              Positioned(
                top: 42,
                left: 175,
                right: 80,
                child: Container(height: 3, color: const Color(0xFF4A4A4A)),
              ),

              // Tables Layout Grid / Positioned Items
              // Row 1: Tables 1, 2, 3, 4
              _PositionedTable(left: 55, top: 12, item: _getTable(1), selectedId: selectedTableNumber, onTap: onTableTap),
              _PositionedTable(left: 120, top: 12, item: _getTable(2), selectedId: selectedTableNumber, onTap: onTableTap),
              _PositionedTable(left: 185, top: 12, item: _getTable(3), selectedId: selectedTableNumber, onTap: onTableTap),
              _PositionedTable(right: 14, top: 12, item: _getTable(4), selectedId: selectedTableNumber, onTap: onTableTap),

              // Row 2: Round Tables 5, 6, 7 & Square Table 8
              _PositionedTable(left: 55, top: 110, item: _getTable(5), selectedId: selectedTableNumber, onTap: onTableTap),
              _PositionedTable(left: 120, top: 110, item: _getTable(6), selectedId: selectedTableNumber, onTap: onTableTap),
              _PositionedTable(left: 185, top: 110, item: _getTable(7), selectedId: selectedTableNumber, onTap: onTableTap),
              _PositionedTable(right: 14, top: 110, item: _getTable(8), selectedId: selectedTableNumber, onTap: onTableTap),

              // Row 3: Tables 10, 11, 12, 9
              _PositionedTable(left: 55, bottom: 12, item: _getTable(10), selectedId: selectedTableNumber, onTap: onTableTap),
              _PositionedTable(left: 120, bottom: 12, item: _getTable(11), selectedId: selectedTableNumber, onTap: onTableTap),
              _PositionedTable(left: 185, bottom: 12, item: _getTable(12), selectedId: selectedTableNumber, onTap: onTableTap),
              _PositionedTable(right: 14, bottom: 12, item: _getTable(9), selectedId: selectedTableNumber, onTap: onTableTap),
            ],
          ),
        ),
      ),
    );
  }

  _TableItem _getTable(int id) {
    return tables.firstWhere((t) => t.id == id, orElse: () => _TableItem(id: id, name: '$id', seats: 4, isRound: false, status: _TableStatus.available));
  }
}

class _PositionedTable extends StatelessWidget {
  const _PositionedTable({
    this.left,
    this.top,
    this.right,
    this.bottom,
    required this.item,
    required this.selectedId,
    required this.onTap,
  });

  final double? left;
  final double? top;
  final double? right;
  final double? bottom;
  final _TableItem item;
  final int selectedId;
  final ValueChanged<_TableItem> onTap;

  @override
  Widget build(BuildContext context) {
    final isSelected = item.id == selectedId;
    final status = isSelected ? _TableStatus.selected : item.status;

    return Positioned(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      child: GestureDetector(
        onTap: () => onTap(item),
        child: _TableGraphicWidget(
          name: item.name,
          seats: item.seats,
          isRound: item.isRound,
          status: status,
        ),
      ),
    );
  }
}

// Graphic Renderer for Table + Chairs (Square vs Round)
class _TableGraphicWidget extends StatelessWidget {
  const _TableGraphicWidget({
    required this.name,
    required this.seats,
    required this.isRound,
    required this.status,
  });

  final String name;
  final int seats;
  final bool isRound;
  final _TableStatus status;

  Color get _statusColor {
    switch (status) {
      case _TableStatus.available:
        return const Color(0xFF1E7D34); // Rich Forest Green
      case _TableStatus.selected:
        return const Color(0xFFF3A808); // Warm Gold
      case _TableStatus.occupied:
        return const Color(0xFFD32F2F); // Rich Crimson Red
      case _TableStatus.unavailable:
        return const Color(0xFF424242); // Dark Charcoal Grey
    }
  }

  Color get _chairColor {
    return const Color(0xFF2C2C2C); // Dark charcoal chair back
  }

  @override
  Widget build(BuildContext context) {
    final double tableSize = isRound ? 42 : 40;

    if (isRound) {
      // Circular Table with Chairs placed in circle
      return SizedBox(
        width: 54,
        height: 54,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            // Radial Chairs
            ...List.generate(seats, (i) {
              final angle = (2 * math.pi / seats) * i;
              const radius = 23.0;
              final cx = radius * math.cos(angle);
              final cy = radius * math.sin(angle);

              return Transform.translate(
                offset: Offset(cx, cy),
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: _chairColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                ),
              );
            }),

            // Table Center Circle
            Container(
              width: tableSize,
              height: tableSize,
              decoration: BoxDecoration(
                color: _statusColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: <BoxShadow>[
                  BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 4, offset: const Offset(0, 1)),
                ],
              ),
              child: Center(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      // Square / Rectangular Table with Chairs on 4 sides
      return SizedBox(
        width: 52,
        height: 52,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            // Top Chairs (2)
            Positioned(
              top: 0,
              left: 11,
              child: Container(width: 11, height: 5, decoration: BoxDecoration(color: _chairColor, borderRadius: BorderRadius.circular(2))),
            ),
            Positioned(
              top: 0,
              right: 11,
              child: Container(width: 11, height: 5, decoration: BoxDecoration(color: _chairColor, borderRadius: BorderRadius.circular(2))),
            ),

            // Bottom Chairs (2)
            Positioned(
              bottom: 0,
              left: 11,
              child: Container(width: 11, height: 5, decoration: BoxDecoration(color: _chairColor, borderRadius: BorderRadius.circular(2))),
            ),
            Positioned(
              bottom: 0,
              right: 11,
              child: Container(width: 11, height: 5, decoration: BoxDecoration(color: _chairColor, borderRadius: BorderRadius.circular(2))),
            ),

            // Left Chair (1)
            Positioned(
              left: 0,
              child: Container(width: 5, height: 12, decoration: BoxDecoration(color: _chairColor, borderRadius: BorderRadius.circular(2))),
            ),

            // Right Chair (1)
            Positioned(
              right: 0,
              child: Container(width: 5, height: 12, decoration: BoxDecoration(color: _chairColor, borderRadius: BorderRadius.circular(2))),
            ),

            // Central Table Box
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _statusColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: <BoxShadow>[
                  BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 4, offset: const Offset(0, 1)),
                ],
              ),
              child: Center(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
  }
}

enum _TableStatus { available, selected, occupied, unavailable }

class _TableItem {
  const _TableItem({
    required this.id,
    required this.name,
    required this.seats,
    required this.isRound,
    required this.status,
  });

  final int id;
  final String name;
  final int seats;
  final bool isRound;
  final _TableStatus status;
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label, required this.desc});

  final Color color;
  final String label;
  final String desc;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: <Widget>[
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: dark ? Colors.white : Colors.black87)),
            Text(desc, style: TextStyle(fontSize: 11.5, color: dark ? Colors.white60 : Colors.black54)),
          ],
        ),
      ],
    );
  }
}

class _SeatCategoryData {
  const _SeatCategoryData({
    required this.title,
    required this.subtitle,
    this.badgeText,
    this.badgeColor,
    this.badgeTextColor,
    required this.total,
    required this.booked,
    required this.free,
    required this.bookedPercent,
    required this.maxGuests,
    required this.availabilityText,
    required this.isAvailable,
  });

  final String title;
  final String subtitle;
  final String? badgeText;
  final Color? badgeColor;
  final Color? badgeTextColor;
  final String total;
  final String booked;
  final String free;
  final double bookedPercent;
  final String maxGuests;
  final String availabilityText;
  final bool isAvailable;
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({required this.number, required this.label, required this.active});

  final String number;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        CircleAvatar(
          radius: 12,
          backgroundColor: active ? AppColors.gold : (dark ? const Color(0xFF2A2D32) : const Color(0xFFF2F4F7)),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: active ? const Color(0xFF1E1500) : (dark ? Colors.white70 : Colors.black54),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
            color: active ? AppColors.goldDeep : (dark ? Colors.white60 : Colors.black54),
          ),
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  const _StepLine();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        color: dark ? const Color(0xFF2A2D32) : const Color(0xFFEAECF0),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
    required this.textColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: textColor,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              color: dark ? Colors.white70 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
}
