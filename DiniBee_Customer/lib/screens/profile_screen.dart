import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../core/theme_controller.dart';
import '../data/repositories/auth_repository.dart';
import '../features/loyalty/provider/loyalty_provider.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _emailNotifications = true;
  String _firstName = '';
  String _lastName = '';
  String _email = '';
  String _phone = '';
  String _createdAt = '';
  int _bookingsCount = 0;
  int _favoritesCount = 0;
  int _reviewsCount = 0;
  bool _isLoading = true;
  bool _emailVerified = false;
  bool _savingProfile = false;
  Uint8List? _profilePhotoBytes;
  final ImagePicker _imagePicker = ImagePicker();

  bool _loyaltyLoadRequested = false;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loyaltyLoadRequested) {
      _loyaltyLoadRequested = true;
      Future<void>.microtask(() {
        if (mounted) {
          LoyaltyProvider.of(context, listen: false).loadBackendRewards();
        }
      });
    }
  }

  Future<void> _loadProfileData() async {
    final cached = await AuthRepository().getCachedUserProfile();
    if (mounted) {
      setState(() {
        _firstName = cached['firstName'] ?? '';
        _lastName = cached['lastName'] ?? '';
        _email = cached['email'] ?? '';
        _phone = cached['phone'] ?? '';
        _createdAt = cached['createdAt'] ?? '';
      });
    }

    final liveUser = await AuthRepository().getProfile();
    final stats = await AuthRepository().getUserStats();

    if (mounted) {
      setState(() {
        if (liveUser != null) {
          _firstName = liveUser['firstName']?.toString() ?? _firstName;
          _lastName = liveUser['lastName']?.toString() ?? _lastName;
          _email = liveUser['email']?.toString() ?? _email;
          _phone = liveUser['phoneNumber']?.toString() ?? _phone;
          _createdAt = liveUser['createdAt']?.toString() ?? _createdAt;
          _emailVerified = liveUser['emailVerified'] == true;
        }
        _bookingsCount = stats['bookings'] ?? 0;
        _favoritesCount = stats['favorites'] ?? 0;
        _reviewsCount = stats['reviews'] ?? 0;
        _isLoading = false;
      });
    }
  }

  String get _fullName {
    final name = '$_firstName $_lastName'.trim();
    return name.isNotEmpty ? name : 'DiniBee Customer';
  }

  String get _initials {
    final f = _firstName.isNotEmpty ? _firstName[0].toUpperCase() : '';
    final l = _lastName.isNotEmpty ? _lastName[0].toUpperCase() : '';
    final init = '$f$l';
    return init.isNotEmpty ? init : 'BE';
  }

  String get _memberSince {
    if (_createdAt.isEmpty) return 'Active Member';
    try {
      final dt = DateTime.parse(_createdAt).toLocal();
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return 'Member since ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return 'Active Member';
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeController = ThemeScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: <Widget>[
          IconButton(
            onPressed: () => _showSettings(context),
            icon:
                const Icon(Icons.settings_outlined, color: AppColors.goldDeep),
          ),
        ],
      ),
      body: ResponsiveBody(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                GestureDetector(
                  onTap: () => _showPhotoPicker(context),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(3.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: <Color>[
                              Color(0xFFFFD700),
                              Color(0xFFD99B00),
                              Color(0xFFFFB800),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: AppColors.goldDeep.withValues(alpha: 0.3),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).colorScheme.surface,
                          ),
                          child: CircleAvatar(
                            radius: 44,
                            backgroundColor: AppColors.goldDeep,
                            backgroundImage: _profilePhotoBytes == null
                                ? null
                                : MemoryImage(_profilePhotoBytes!),
                            child: _profilePhotoBytes == null
                                ? Text(
                                    _initials,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 26,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.gold,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.surface,
                              width: 2.5,
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 16,
                            color: Color(0xFF201700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(_fullName,
                          style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 2),
                      Text(_email.isNotEmpty ? _email : 'No email linked',
                          style: Theme.of(context).textTheme.bodySmall),
                      Text(_phone.isNotEmpty ? _phone : 'No phone linked',
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 7),
                      StatusPill(
                          label: _emailVerified ? 'Verified Member' : 'Email not verified', color: AppColors.goldDeep),
                      const SizedBox(height: 5),
                      Text(_memberSince,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 14),
              child: Row(
                children: <Widget>[
                  Expanded(
                      child: _ProfileStat(
                          icon: Icons.calendar_month_outlined,
                          value: '$_bookingsCount',
                          label: 'Bookings')),
                  const SizedBox(height: 44, child: VerticalDivider()),
                  Expanded(
                      child: _ProfileStat(
                          icon: Icons.favorite_border_rounded,
                          value: '$_favoritesCount',
                          label: 'Favorites')),
                  const SizedBox(height: 44, child: VerticalDivider()),
                  Expanded(
                      child: _ProfileStat(
                          icon: Icons.star_border_rounded,
                          value: '$_reviewsCount',
                          label: 'Reviews')),
                  const SizedBox(height: 44, child: VerticalDivider()),
                  const Expanded(
                      child: _ProfileStat(
                          icon: Icons.local_activity_outlined,
                          value: '—',
                          label: 'Coupons')),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _SectionLabel('Personal Information'),
            const SizedBox(height: 7),
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  _ProfileInfoRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Full Name',
                    value: _fullName,
                    onTap: () => _showEditProfile(context),
                  ),
                  const Divider(height: 1),
                  _ProfileInfoRow(
                    icon: Icons.phone_outlined,
                    label: 'Phone Number',
                    value: _phone.isNotEmpty ? _phone : 'Not set',
                    onTap: () => _showEditProfile(context),
                  ),
                  const Divider(height: 1),
                  _ProfileInfoRow(
                    icon: Icons.mail_outline_rounded,
                    label: 'Email Address',
                    value: _email.isNotEmpty ? _email : 'Not set',
                    onTap: () => _showEditProfile(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _SectionLabel('Preferences'),
            const SizedBox(height: 7),
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  SwitchListTile.adaptive(
                    value: _emailNotifications,
                    onChanged: (value) =>
                        setState(() => _emailNotifications = value),
                    activeTrackColor: AppColors.gold,
                    secondary: const Icon(Icons.notifications_none_rounded,
                        color: AppColors.goldDeep),
                    title: const Text('Email Notifications'),
                    subtitle: const Text('Receive updates about your bookings.',
                        style: TextStyle(fontSize: 9)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    value: themeController.isDark,
                    onChanged: themeController.setDarkMode,
                    activeTrackColor: AppColors.gold,
                    secondary: Icon(
                      themeController.isDark
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                      color: AppColors.goldDeep,
                    ),
                    title: const Text('Dark Mode'),
                    subtitle: Text(
                      themeController.isDark
                          ? 'Dark theme is active.'
                          : 'Light theme is active.',
                      style: const TextStyle(fontSize: 9),
                    ),
                  ),
                  const Divider(height: 1),
                  Builder(
                    builder: (context) {
                      final loyalty = LoyaltyProvider.of(context);
                      final String value;
                      if (loyalty.loadingBackend && !loyalty.hasLoadedBackend) {
                        value = 'Loading...';
                      } else if (loyalty.hasLoadedBackend) {
                        value =
                            '${loyalty.account.pointsBalance} Pts • ${loyalty.account.memberTier}';
                      } else if (loyalty.backendError != null) {
                        value = 'Tap to retry';
                      } else {
                        value =
                            '${loyalty.account.pointsBalance} Pts • ${loyalty.account.memberTier}';
                      }
                      return _ProfileInfoRow(
                        icon: Icons.workspace_premium_rounded,
                        label: 'Loyalty & Rewards',
                        value: value,
                        onTap: () async {
                          await Navigator.pushNamed(
                              context, AppRoutes.loyaltyDashboard);
                          if (context.mounted) {
                            LoyaltyProvider.of(context, listen: false)
                                .loadBackendRewards();
                          }
                        },
                      );
                    },
                  ),
                  const Divider(height: 1),
                  _ProfileInfoRow(
                    icon: Icons.card_membership_rounded,
                    label: 'DiniBee VIP Membership',
                    value: 'Unlock Food Pre-Ordering & Zero Fees',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.vipMembership),
                  ),
                  const Divider(height: 1),
                  _ProfileInfoRow(
                    icon: Icons.payment_outlined,
                    label: 'Payment Methods',
                    value: 'UPI, Card, Net Banking & Cash',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.paymentMethods),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(height: 20),
            const _SectionLabel('Legal & Support'),
            const SizedBox(height: 7),
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  _ProfileInfoRow(
                    icon: Icons.help_outline_rounded,
                    label: 'Customer FAQ',
                    value: 'DineIn, Takeaway & DineTicket FAQ',
                    onTap: () => _showPolicySheet(context, 'Help & Support'),
                  ),
                  const Divider(height: 1),
                  _ProfileInfoRow(
                    icon: Icons.description_outlined,
                    label: 'Customer Terms & Conditions',
                    value: 'Read DiniBee terms of service',
                    onTap: () => _showPolicySheet(context, 'Terms & Conditions'),
                  ),
                  const Divider(height: 1),
                  _ProfileInfoRow(
                    icon: Icons.receipt_long_outlined,
                    label: 'Cancellation & Refund Policy',
                    value: 'Read cancellation & refund rules',
                    onTap: () => _showPolicySheet(context, 'Cancellation Policy'),
                  ),
                  const Divider(height: 1),
                  _ProfileInfoRow(
                    icon: Icons.privacy_tip_outlined,
                    label: 'Privacy Policy',
                    value: 'How we protect your data',
                    onTap: () => _showPolicySheet(context, 'Privacy Policy'),
                  ),
                  const Divider(height: 1),
                  _ProfileInfoRow(
                    icon: Icons.gavel_outlined,
                    label: 'Grievance / Complaints Policy',
                    value: 'Process for raising complaints',
                    onTap: () => _showPolicySheet(context, 'Grievance Policy'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.goldDeep,
                side: const BorderSide(color: AppColors.gold),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Log Out'),
            ),
            TextButton(
              onPressed: () => _confirmDeleteAccount(context),
              child: Text(
                'Delete Account',
                style: TextStyle(
                    color: Colors.red.shade400),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BookEatBottomNavigation(currentIndex: 4),
    );
  }

  void _showPolicySheet(BuildContext context, String type) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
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
Customers should report incorrect or missing items as soon as reasonably possible. DiniBee may investigate with the Restaurant and provide an appropriate resolution.

6. Food Quality Complaints
Food-quality, freshness, hygiene or preparation complaints may be investigated with the Restaurant. The Restaurant is responsible for food it prepares and supplies.

7. DineIn Cancellation & No-Show
DineIn cancellations are subject to booking conditions and any Restaurant-specific cancellation/no-show rules disclosed to the customer.

8. DineTicket Cancellation
Customers may leave a DineTicket queue where functionality is available.

9. Refund Processing
Approved online refunds are generally returned through the applicable payment channel.

10. Contact
Customer Support Email: support@dinibee.com | Phone: +91 98765 43210
''';
        } else if (type == 'Terms & Conditions') {
          title = 'DiniBee - Customer Terms & Conditions';
          content = '''
1. About DiniBee
These Customer Terms govern access to and use of the DiniBee application, website and related services. DiniBee is a technology platform connecting customers with participating restaurants.

2. DiniBee Is Not the Food Preparer
Food and beverages are prepared, cooked, packed and supplied by the respective Restaurant Partner. DiniBee does not prepare, cook, manufacture or directly supply food.

3. Restaurant Responsibility
Restaurants are responsible for food preparation, food safety, hygiene, ingredients, allergens, quality, packaging, menu accuracy, item availability and licences.

4. DineIn, Takeaway & DineTicket
- DineIn: Discovery and live seat-capacity management.
- Takeaway: Pre-order food and collect directly from the Restaurant (no delivery fee).
- DineTicket: Digital restaurant queue and token-management service.

5. Loyalty Coins / Points
Customers earn 1 reward point per qualifying minute recorded between check-in and checkout (Min order ₹149). 60 points = ₹6 discount value (₹0.10/point).

6. Acceptance
By using DiniBee, you acknowledge and agree to these Terms.
''';
        } else if (type == 'Help & Support') {
          title = 'DiniBee - Customer FAQ';
          content = '''
A. ABOUT DINIBEE
Q: What is DiniBee?
A: DiniBee is a technology platform connecting customers with participating restaurants and providing DineIn, Takeaway and DineTicket services.

B. DINEIN – LIVE SEAT AVAILABILITY & BOOKING
Q: Can I see restaurant seat availability live?
A: Yes, where the Restaurant has enabled live seat-capacity management. DiniBee displays live seating cycles (45-min cycles).

C. DINIBEE DINEIN COINS / POINTS
Q: How do I earn points?
A: Earn 1 point per minute between check-in and checkout for qualifying DineIn visits (Min order ₹149). 60 points = ₹6 discount value.

D. TAKEAWAY
Q: Does DiniBee deliver takeaway?
A: Standard Takeaway is customer collection directly from the Restaurant with zero delivery fees.

E. DINETICKET
Q: What is DineTicket?
A: DineTicket is DiniBee's digital restaurant queue and token-management service showing live queue position.
''';
        } else if (type == 'Grievance Policy') {
          title = 'DiniBee - Grievance / Complaints Policy';
          content = '''
1. Purpose
This Grievance / Complaints Policy explains how customers and other users can raise complaints about DiniBee services.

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
DiniBee respects your privacy. We process personal information including location (for restaurant discovery and check-in verification), contact info, and booking history strictly in accordance with applicable laws to provide and improve our services.

Your data is protected and never sold to third parties. For privacy inquiries, contact support@dinibee.com.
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
                      color: Theme.of(context).colorScheme.outline,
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
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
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
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              height: 1.6,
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

  void _showPhotoPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Change Profile Photo',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.gold,
                child: Icon(Icons.photo_library_rounded, color: Color(0xFF201700)),
              ),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(ctx);
                await _pickProfilePhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.gold,
                child: Icon(Icons.camera_alt_rounded, color: Color(0xFF201700)),
              ),
              title: const Text('Take a Photo'),
              onTap: () async {
                Navigator.pop(ctx);
                await _pickProfilePhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.redAccent,
                child: Icon(Icons.delete_outline_rounded, color: Colors.white),
              ),
              title: const Text('Remove Current Photo'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _profilePhotoBytes = null);
                showBookEatMessage(context, 'Profile photo reset to default avatar.');
              },
            ),
          ],
        ),
      ),
    );
  }


  Future<void> _pickProfilePhoto(ImageSource source) async {
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _profilePhotoBytes = bytes);
      showBookEatMessage(context, 'Profile photo selected.');
    } catch (_) {
      if (!mounted) return;
      showBookEatMessage(context, 'Unable to open photo picker.');
    }
  }

  Future<void> _showEditProfile(BuildContext context) async {
    if (_savingProfile) return;
    final nameController = TextEditingController(text: _fullName == 'DiniBee Customer' ? '' : _fullName);
    final phoneController = TextEditingController(text: _phone);
    final emailController = TextEditingController(text: _email);

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Personal Information'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Changing your email may require verification again.',
                style: TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save')),
        ],
      ),
    );

    if (shouldSave != true || !mounted) {
      nameController.dispose();
      phoneController.dispose();
      emailController.dispose();
      return;
    }

    final fullName = nameController.text.trim();
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();

    if (fullName.length < 2) {
      showBookEatMessage(context, 'Please enter your full name.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      showBookEatMessage(context, 'Please enter a valid email address.');
      return;
    }
    if (phone.replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
      showBookEatMessage(context, 'Please enter a valid phone number.');
      return;
    }

    final parts = fullName.split(RegExp(r'\s+'));
    final firstName = parts.first;
    final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '.';

    setState(() => _savingProfile = true);
    final result = await AuthRepository().updateCustomerProfile(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phoneNumber: phone,
    );
    if (!mounted) return;
    setState(() => _savingProfile = false);

    if (!result.success) {
      showBookEatMessage(context, result.errorMessage ?? 'Unable to update profile.');
      return;
    }
    await _loadProfileData();
    if (!mounted) return;
    showBookEatMessage(context, 'Personal information updated successfully.');
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can sign back in at any time.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: const Color(0xFF201700),
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (shouldLogout == true && context.mounted) {
      LoyaltyProvider.of(context, listen: false).reset();
      await AuthRepository().logout();
      if (!context.mounted) return;
      Navigator.pushNamedAndRemoveUntil(
          context, AppRoutes.splash, (_) => false);
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'Are you sure you want to permanently delete your account? All your personal information, saved preferences, and booking records will be removed. This action cannot be undone.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );

    if (shouldDelete == true && context.mounted) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope(
          canPop: false,
          child: Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Deleting account...'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      try {
        LoyaltyProvider.of(context, listen: false).reset();
        await AuthRepository().deleteAccount();
      } catch (_) {}

      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      showBookEatMessage(context, 'Your account has been deleted.');
      Navigator.pushNamedAndRemoveUntil(
          context, AppRoutes.splash, (_) => false);
    }
  }

  void _showSettings(BuildContext context) {
    final themeController = ThemeScope.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Quick Settings',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: themeController.isDark,
                onChanged: themeController.setDarkMode,
                activeTrackColor: AppColors.gold,
                secondary: const Icon(Icons.contrast_rounded,
                    color: AppColors.goldDeep),
                title: const Text('Dark Mode'),
                subtitle: const Text('Switch the entire DiniBee experience.'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.language_rounded,
                    color: AppColors.goldDeep),
                title: const Text('Language'),
                subtitle: const Text('English'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () =>
                    showBookEatMessage(context, 'Language selector opened.'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat(
      {required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Icon(icon, color: AppColors.goldDeep, size: 21),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        Text(label,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 9)),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(label, style: Theme.of(context).textTheme.titleMedium);
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: AppColors.goldDeep),
            const SizedBox(width: 12),
            Expanded(child: Text(label)),
            if (value.isNotEmpty)
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(width: 5),
            const Icon(Icons.chevron_right_rounded, size: 19),
          ],
        ),
      ),
    );
  }
}
