import 'package:flutter/material.dart';

import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../widgets/common_widgets.dart';

enum BookingType {
  regular,
  group,
  corporate,
}

class BookingTypeSelectionScreen extends StatefulWidget {
  const BookingTypeSelectionScreen({super.key});

  @override
  State<BookingTypeSelectionScreen> createState() => _BookingTypeSelectionScreenState();
}

class _BookingTypeSelectionScreenState extends State<BookingTypeSelectionScreen> {
  BookingType _selectedType = BookingType.regular;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Select Booking Type', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ResponsiveBody(
          child: Column(
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'How would you like to dine?',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Choose the booking type that fits your occasion best.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 20),

                      // 1. Regular Booking Option
                      _BookingTypeCard(
                        type: BookingType.regular,
                        selected: _selectedType == BookingType.regular,
                        title: 'Regular Booking',
                        subtitle: 'Normal table reservation for individual or small dining.',
                        icon: Icons.table_restaurant_rounded,
                        badgeText: 'STANDARD',
                        badgeColor: AppColors.gold,
                        onSelect: () => setState(() => _selectedType = BookingType.regular),
                        dark: dark,
                      ),
                      const SizedBox(height: 14),

                      // 2. Group Booking Option (commented out as requested)
                      /*
                      _BookingTypeCard(
                        type: BookingType.group,
                        selected: _selectedType == BookingType.group,
                        title: 'Group Booking',
                        subtitle: 'Friends & Family. Send invite link, allow individual ordering per guest, and split bill seamlessly.',
                        icon: Icons.groups_rounded,
                        badgeText: 'COLLABORATIVE',
                        badgeColor: const Color(0xFFD69E00),
                        onSelect: () => setState(() => _selectedType = BookingType.group),
                        dark: dark,
                      ),
                      const SizedBox(height: 14),
                      */

                      // 3. Corporate Booking Option
                      _BookingTypeCard(
                        type: BookingType.corporate,
                        selected: _selectedType == BookingType.corporate,
                        title: 'Corporate Booking',
                        subtitle: 'Company lunches, team dinners & business meetings. Individual orders, budget tracking, and corporate invoice billing.',
                        icon: Icons.business_rounded,
                        badgeText: 'BUSINESS',
                        badgeColor: const Color(0xFF2563EB),
                        onSelect: () => setState(() => _selectedType = BookingType.corporate),
                        dark: dark,
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom CTA
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _onContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: const Color(0xFF201700),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: const Text(
                      'CONTINUE',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onContinue() {
    switch (_selectedType) {
      case BookingType.regular:
        Navigator.pushNamed(context, AppRoutes.bookingDateTime);
        break;
      case BookingType.group:
        Navigator.pushNamed(context, AppRoutes.groupBookingCreate);
        break;
      case BookingType.corporate:
        Navigator.pushNamed(context, AppRoutes.corporateBookingCreate);
        break;
    }
  }
}

class _BookingTypeCard extends StatelessWidget {
  const _BookingTypeCard({
    required this.type,
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badgeText,
    required this.badgeColor,
    required this.onSelect,
    required this.dark,
  });

  final BookingType type;
  final bool selected;
  final String title;
  final String subtitle;
  final IconData icon;
  final String badgeText;
  final Color badgeColor;
  final VoidCallback onSelect;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? AppColors.gold
        : (dark ? const Color(0xFF2C2F36) : const Color(0xFFEAECF0));
    final bgColor = selected
        ? (dark ? const Color(0xFF2D2512) : const Color(0xFFFFFDF5))
        : (dark ? const Color(0xFF1E2125) : Colors.white);

    return InkWell(
      onTap: onSelect,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: selected ? 2.0 : 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.2 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Radio<BookingType>(
              value: type,
              groupValue: selected ? type : null,
              onChanged: (_) => onSelect(),
              activeColor: AppColors.goldDeep,
              visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(icon, size: 18, color: AppColors.goldDeep),
                          const SizedBox(width: 6),
                          Text(
                            title,
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: badgeColor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: dark ? Colors.white70 : const Color(0xFF475569),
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
}
