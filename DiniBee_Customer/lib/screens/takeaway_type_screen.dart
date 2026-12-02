import 'package:flutter/material.dart';

import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../widgets/common_widgets.dart';

enum TakeawayType {
  regular,
  onTheWay,
}

class TakeawayTypeSelectionScreen extends StatefulWidget {
  const TakeawayTypeSelectionScreen({super.key});

  @override
  State<TakeawayTypeSelectionScreen> createState() => _TakeawayTypeSelectionScreenState();
}

class _TakeawayTypeSelectionScreenState extends State<TakeawayTypeSelectionScreen> {
  TakeawayType _selectedType = TakeawayType.regular;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Select Takeaway Option', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ResponsiveBody(
          child: Column(
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Takeaway Services',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Order ahead for pickup or discover restaurants directly along your driving route.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 20),

                      // 1. Regular Takeaway Option
                      _TakeawayOptionCard(
                        type: TakeawayType.regular,
                        selected: _selectedType == TakeawayType.regular,
                        title: 'Regular Takeaway',
                        subtitle: 'Browse nearby restaurants, pre-order food, choose pickup time, and collect your takeaway order.',
                        icon: Icons.shopping_bag_outlined,
                        badgeText: 'STANDARD PICKUP',
                        badgeColor: AppColors.gold,
                        onSelect: () => setState(() => _selectedType = TakeawayType.regular),
                        dark: dark,
                      ),
                      const SizedBox(height: 14),

                      // 2. On-the-Way Takeaway Option
                      _TakeawayOptionCard(
                        type: TakeawayType.onTheWay,
                        selected: _selectedType == TakeawayType.onTheWay,
                        title: 'On-the-Way Takeaway',
                        subtitle: 'Set current location & destination to find restaurants on your route. Tap LEAVING NOW, update live ETA & pick up as you arrive.',
                        icon: Icons.alt_route_rounded,
                        badgeText: 'ON THE GO',
                        badgeColor: const Color(0xFFD69E00),
                        onSelect: () => setState(() => _selectedType = TakeawayType.onTheWay),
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
    if (_selectedType == TakeawayType.regular) {
      Navigator.pushNamed(context, AppRoutes.takeaway);
    } else {
      Navigator.pushNamed(context, AppRoutes.takeawayOnTheWay);
    }
  }
}

class _TakeawayOptionCard extends StatelessWidget {
  const _TakeawayOptionCard({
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

  final TakeawayType type;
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
            Radio<TakeawayType>(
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Icon(icon, size: 19, color: AppColors.goldDeep),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: badgeColor),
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
