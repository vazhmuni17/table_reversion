import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/network/api_config.dart';
import '../../core/theme_controller.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/settings/state/settings_provider.dart';
import '../../widgets/server_config_dialog.dart';
import '../../widgets/ui_components.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.onOpenProfile,
    required this.onOpenEditRestaurant,
    required this.onOpenCategories,
    required this.onOpenAnalytics,
    required this.onOpenEarnings,
    required this.onOpenTaxes,
    required this.onLogout,
    this.onOpenCustomers,
    this.onOpenPayments,
    this.onOpenInvoices,
    this.onOpenNotifications,
    this.onOpenChangePassword,
    this.onOpenSecurity,
    this.onOpenTakeawayOperations,
    this.onOpenDiniTicketOperations,
    super.key,
  });

  final VoidCallback onOpenProfile;
  final VoidCallback onOpenEditRestaurant;
  final VoidCallback onOpenCategories;
  final VoidCallback onOpenAnalytics;
  final VoidCallback onOpenEarnings;
  final VoidCallback onOpenTaxes;
  final VoidCallback onLogout;
  final VoidCallback? onOpenCustomers;
  final VoidCallback? onOpenPayments;
  final VoidCallback? onOpenInvoices;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenChangePassword;
  final VoidCallback? onOpenSecurity;
  final VoidCallback? onOpenTakeawayOperations;
  final VoidCallback? onOpenDiniTicketOperations;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = context.read<OwnerSessionProvider>();
      if (session.isAuthenticated && session.hasRestaurant) {
        context.read<SettingsProvider>().loadSettings(
              token: session.token!,
              restaurantId: session.session!.restaurantId.toString(),
            );
      }
    });
  }

  bool _notifications = true;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    final themeCtrl = context.watch<PartnerThemeController>();
    final isDark = themeCtrl.isDark;
    final operationTiles = <Widget>[
      if (session.hasRestaurant)
        SettingTile(
          icon: Icons.storefront_outlined,
          title: 'Restaurant Information',
          subtitle: 'Update restaurant name, address and contact',
          onTap: widget.onOpenEditRestaurant,
        ),
      if (session.hasRestaurant)
        SettingTile(
          icon: Icons.schedule_outlined,
          title: 'Opening Hours',
          subtitle: 'Set your restaurant opening and closing times',
          onTap: widget.onOpenEditRestaurant,
        ),
      if (session.hasRestaurant)
        SettingTile(
          icon: Icons.restaurant_menu_outlined,
          title: 'Menu Settings',
          subtitle: 'Manage categories and restaurant menu preferences',
          onTap: widget.onOpenCategories,
        ),
      if (session.hasTakeaway)
        SettingTile(
          icon: Icons.shopping_bag_outlined,
          title: 'Takeaway Operations',
          subtitle: 'Manage regular and On-the-Way takeaway preferences',
          onTap: widget.onOpenTakeawayOperations,
        ),
      if (session.hasDiniTicket)
        SettingTile(
          icon: Icons.confirmation_number_outlined,
          title: 'DiniTicket Operations',
          subtitle: 'Manage token capacity, hours and pre-bookings',
          onTap: widget.onOpenDiniTicketOperations,
        ),
      SettingTile(
        icon: Icons.percent_rounded,
        title: 'Taxes & Charges',
        subtitle: 'Manage taxes, service charges and other fees',
        onTap: widget.onOpenTaxes,
      ),
      SettingTile(
        icon: Icons.analytics_outlined,
        title: 'Reports & Analytics',
        subtitle: 'Review performance and sales insights',
        onTap: widget.onOpenAnalytics,
      ),
      SettingTile(
        icon: Icons.people_alt_outlined,
        title: 'Customers',
        subtitle: 'Regular, group and corporate customer history',
        onTap: widget.onOpenCustomers,
      ),
      SettingTile(
        icon: Icons.payments_outlined,
        title: 'Payments',
        subtitle: 'Review payments across enabled services',
        onTap: widget.onOpenPayments,
      ),
      SettingTile(
        icon: Icons.request_quote_outlined,
        title: 'Invoices',
        subtitle: 'Generate and track corporate invoices',
        onTap: widget.onOpenInvoices,
      ),
      SettingTile(
        icon: Icons.notifications_none_rounded,
        title: 'Operational Notifications',
        subtitle: 'Booking, order, arrival and payment events',
        onTap: widget.onOpenNotifications,
      ),
    ];

    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(
            title: 'Settings',
            subtitle: 'Manage your restaurant and app preferences',
            actions: [
              IconButton(
                onPressed: widget.onOpenNotifications,
                icon: const Badge(smallSize: 7, backgroundColor: AppColors.primary, child: Icon(Icons.notifications_none_rounded, size: 21)),
              ),
            ],
          ),
          const EmptySpace(15),
          SurfaceCard(
            backgroundColor: AppColors.peachSoft,
            borderColor: AppColors.peach,
            onTap: session.hasRestaurant ? widget.onOpenEditRestaurant : null,
            child: Row(
              children: [
                const RestaurantLogo(radius: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.hasRestaurant ? session.session?.restaurantName ?? 'No Restaurant Found' : 'No Restaurant Found',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: isDark ? AppColors.darkText : AppColors.ink),
                      ),
                      Text(
                        session.hasRestaurant ? 'Restaurant ID: ${session.session?.restaurantId ?? ''}' : 'Complete onboarding to start',
                        style: TextStyle(fontSize: 9, color: isDark ? AppColors.darkMuted : AppColors.body),
                      ),
                      const SizedBox(height: 4),
                      if (session.hasRestaurant && session.session != null) StatusPill(label: session.session!.approvalStatus.label, color: AppColors.success, background: AppColors.successSoft, icon: Icons.verified_outlined),
                    ],
                  ),
                ),
                if (session.hasRestaurant)
                  Icon(Icons.chevron_right_rounded, color: isDark ? AppColors.darkMuted : AppColors.body),
              ],
            ),
          ),
          const EmptySpace(12),
          _SettingsGroup(
            title: 'Account Settings',
            children: [
              SettingTile(icon: Icons.person_outline_rounded, title: 'Profile Information', subtitle: 'Update your personal and account details', onTap: widget.onOpenProfile),
              const Divider(),
              SettingTile(icon: Icons.lock_outline_rounded, title: 'Change Password', subtitle: 'Update your account password', onTap: widget.onOpenChangePassword),
              const Divider(),
              SettingTile(icon: Icons.security_outlined, title: 'Security', subtitle: 'Manage login sessions and two-step verification', onTap: widget.onOpenSecurity),
            ],
          ),
          const EmptySpace(10),
          _SettingsGroup(
            title: 'Business Settings',
            children: [
              for (var index = 0;
                  index < operationTiles.length;
                  index++) ...[
                if (index > 0) const Divider(),
                operationTiles[index],
              ],
            ],
          ),
          const EmptySpace(10),
          _SettingsGroup(
            title: 'App Settings',
            children: [
              SettingTile(
                icon: Icons.notifications_none_rounded,
                title: 'Notifications',
                subtitle: 'Manage notification preferences',
                trailing: Switch.adaptive(
                  value: _notifications,
                  activeThumbColor: AppColors.primary,
                  activeTrackColor: AppColors.primary.withValues(alpha: 0.4),
                  onChanged: (value) => setState(() => _notifications = value),
                ),
              ),
              const Divider(),
              SettingTile(icon: Icons.language_rounded, title: 'Language', subtitle: 'Change app language', trailing: const Row(mainAxisSize: MainAxisSize.min, children: [Text('English', style: TextStyle(fontSize: 9, color: AppColors.body)), Icon(Icons.chevron_right_rounded, size: 18)]), onTap: () => showAppMessage(context, 'Language selector opened.')),
              const Divider(),
              SettingTile(
                icon: Icons.dark_mode_outlined,
                title: 'Theme',
                subtitle: isDark ? 'Dark theme active' : 'Choose app theme',
                trailing: Switch.adaptive(
                  value: isDark,
                  activeThumbColor: AppColors.primary,
                  activeTrackColor: AppColors.primary.withValues(alpha: 0.4),
                  onChanged: (value) async {
                    await themeCtrl.setDarkMode(value);
                    if (context.mounted) {
                      showAppMessage(context, value ? 'Dark theme enabled.' : 'Light theme enabled.');
                    }
                  },
                ),
              ),
              const Divider(),
              SettingTile(
                icon: Icons.dns_outlined,
                title: 'Server Configuration',
                subtitle: 'API: ${ApiConfig.baseUrl}',
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () async {
                  await showServerConfigDialog(context);
                  if (mounted) setState(() {});
                },
              ),
            ],
          ),
          const EmptySpace(10),
          _SettingsGroup(
            title: 'Support & Others',
            children: [
              SettingTile(icon: Icons.help_outline_rounded, title: 'Help & Support / FAQ', subtitle: 'Customer & Restaurant FAQ', onTap: () => _showPolicySheet(context, 'Help & Support')),
              const Divider(),
              SettingTile(icon: Icons.description_outlined, title: 'Terms & Conditions', subtitle: 'Restaurant Partner Terms & Conditions', onTap: () => _showPolicySheet(context, 'Terms & Conditions')),
              const Divider(),
              SettingTile(icon: Icons.receipt_long_outlined, title: 'Cancellation & Refund Policy', subtitle: 'Read cancellation & refund policies', onTap: () => _showPolicySheet(context, 'Cancellation Policy')),
              const Divider(),
              SettingTile(icon: Icons.privacy_tip_outlined, title: 'Privacy Policy', subtitle: 'Read DiniBee privacy policy', onTap: () => _showPolicySheet(context, 'Privacy Policy')),
              const Divider(),
              SettingTile(icon: Icons.gavel_outlined, title: 'Grievance / Complaints Policy', subtitle: 'Process for raising complaints', onTap: () => _showPolicySheet(context, 'Grievance Policy')),
              const Divider(),
              SettingTile(icon: Icons.logout_rounded, title: 'Log Out', subtitle: 'Log out from your account', color: AppColors.danger, onTap: () => _confirmLogout(context)),
            ],
          ),
        ],
      ),
    );
  }

  void _showPolicySheet(BuildContext context, String type) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        String title = 'DiniBee - Legal & Information';
        String content = '';

        if (type == 'Cancellation Policy') {
          title = 'DiniBee - Cancellation & Refund Policy';
          content = '''
1. General Principle
Cancellation and refund outcomes depend on the service, order status, Restaurant acceptance/preparation status, payment method, reason for cancellation and applicable law.

2. Takeaway Cancellation
A customer may request cancellation, but approval may depend on whether the Restaurant has accepted or started preparing the order.

3. Takeaway Refunds
Eligible refunds may apply for Restaurant cancellation, unavailable items, duplicate payments, certain verified order issues or other approved circumstances.

4. No-Show / Failure to Collect
If a customer does not collect an accepted order, a refund may not be available, particularly where food has already been prepared.

5. Incorrect or Missing Items
Customers should report incorrect or missing items as soon as reasonably possible. DiniBee may investigate with the Restaurant.

6. Food Quality Complaints
Food quality, freshness, hygiene or preparation complaints may be investigated with the Restaurant.

7. DineIn Cancellation & No-Show
DineIn cancellations are subject to booking conditions and Restaurant-specific cancellation/no-show rules.

8. DiniTicket Cancellation
Customers may leave a DiniTicket queue where functionality is available.

9. Refund Processing & Contact
Approved refunds are processed via original payment methods. For assistance contact DiniBee Customer Support.
''';
        } else if (type == 'Terms & Conditions') {
          title = 'DiniBee - Restaurant Partner Terms';
          content = '''
1. DiniBee Platform Role
DiniBee provides technology, booking, ordering, queue, check-in/check-out, rewards and related platform functionality. DiniBee does not prepare, cook, pack or directly supply food.

2. Restaurant Responsibility
The Restaurant Partner remains responsible for its premises, employees, kitchen, food preparation, ingredients, allergens, food safety, hygiene, menu, pricing and seating.

3. DineIn Live Capacity & Bookings
The Restaurant shall provide accurate seating capacity information and configure available DineIn capacity in 45-minute booking refresh cycles.

4. Check-in, Dining Timer & Check-out
The Restaurant shall use the DiniBee system to support customer check-in via QR, location, or verified entry, and record checkout to release capacity.

5. DiniBee Coins / Customer Rewards
DiniBee Coins/Points are a promotional loyalty benefit provided by DiniBee (Standard min order ₹149, 1 pt/min, ₹0.10/pt value).

6. Menu, Price & Availability
The Restaurant Partner determines and manages its menu items, descriptions, availability, and prices accurately.
''';
        } else if (type == 'Help & Support') {
          title = 'DiniBee - Customer & Partner FAQ';
          content = '''
A. ABOUT DINIBEE
DiniBee is a technology platform connecting customers with participating restaurants providing DineIn, Takeaway, and DiniTicket services.

B. DINEIN LIVE SEAT AVAILABILITY & BOOKING
DineIn allows customers to view live seating capacity, book seats, and manage dining visits in 45-minute booking cycles.

C. DINIBEE DINEIN COINS / POINTS
Customers earn 1 reward point per qualifying minute recorded between check-in and checkout (Min order ₹149). 60 points = ₹6 discount value (₹0.10/point).

D. TAKEAWAY
Pre-order food from participating Restaurants and collect directly from the restaurant with zero delivery fee.

E. DINITICKET
Digital restaurant queue and token-management service showing live queue position and estimated wait time.
''';
        } else if (type == 'Grievance Policy') {
          title = 'DiniBee - Grievance / Complaints Policy';
          content = '''
1. Purpose
This Grievance / Complaints Policy explains how customers and users can raise complaints about DiniBee services.

2. What You Can Complain About
Complaints may relate to account issues, orders, bookings, payments, refunds, Platform functionality, privacy concerns, Restaurant-related service issues or other DiniBee-supported services.

3. First-Level Support
Customers should first contact DiniBee through the in-app support function or customer support channels and provide the relevant order/booking reference and details.

4. Information to Provide
Provide name, contact details, order/booking ID, date/time, Restaurant name, description of the issue and supporting evidence. Do not send passwords, OTPs or full payment card credentials.

5. Restaurant-Related Complaints
DiniBee may forward or discuss relevant complaints with the Restaurant Partner because the Restaurant is responsible for food preparation, food quality, menu info and operations.

6. Grievance Officer Contact
Email: grievance@dinibee.com | Phone: +91 98765 43210
Response Time: DiniBee aims to acknowledge and address complaints within statutory timeframes.
''';
        } else {
          title = 'DiniBee - Privacy Policy';
          content = '''
DiniBee respects customer and partner privacy. Personal data including contact details, location data for restaurant discovery, and booking/order history is processed strictly in accordance with applicable laws to fulfill platform services.

For privacy inquiries or account data requests, please contact DiniBee Customer Support through the app.
''';
        }

        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, controller) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkBorder : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.darkText : AppColors.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, size: 20, color: isDark ? AppColors.darkText : null),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: ListView(
                    controller: controller,
                    children: [
                      Text(
                        content,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.6,
                          color: isDark ? AppColors.darkBody : AppColors.body,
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
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to manage the restaurant.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Log Out')),
        ],
      ),
    );
    if (result == true) widget.onLogout();
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.darkText : AppColors.ink,
            ),
          ),
        ),
        SurfaceCard(padding: EdgeInsets.zero, child: Column(children: children)),
      ],
    );
  }
}
