import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/business_service.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/settings/state/settings_provider.dart';
import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';
import 'edit_restaurant_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = context.read<OwnerSessionProvider>();
      final settings = context.read<SettingsProvider>();
      if (session.isAuthenticated && session.hasRestaurant && settings.profile == null && !settings.isLoading) {
        settings.loadSettings(
          token: session.token!,
          restaurantId: session.session!.restaurantId.toString(),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    final settings = context.watch<SettingsProvider>();
    final profile = settings.profile;
    final restaurant = settings.restaurant;

    return DetailPageScaffold(
      currentIndex: 0,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(title: 'Profile', subtitle: 'Manage your personal information', showBack: true),
            const EmptySpace(15),
            SurfaceCard(
              backgroundColor: AppColors.peachSoft,
              borderColor: AppColors.peach,
              child: Row(
                children: [
                  const RestaurantLogo(radius: 29),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(session.hasRestaurant ? session.session?.restaurantName ?? 'No Restaurant Found' : 'No Restaurant Found', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        Text(session.hasRestaurant ? 'Restaurant ID: ${session.session?.restaurantId ?? ''}' : 'Complete onboarding to start', style: const TextStyle(fontSize: 9, color: AppColors.body)),
                        const SizedBox(height: 4),
                        if (session.hasRestaurant && session.session != null) StatusPill(label: session.session!.approvalStatus.label, color: AppColors.success, background: AppColors.successSoft, icon: Icons.verified_outlined),
                      ],
                    ),
                  ),
                  if (session.hasRestaurant)
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EditRestaurantScreen(
                            onRootSelected: widget.onRootSelected,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 14),
                      label: const Text('Edit', style: TextStyle(fontSize: 9)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            ),
            const EmptySpace(12),
            _ProfileGroup(
              title: 'Personal Information',
              onEdit: () => _showEditProfileDialog(context, profile),
              children: [
                _ProfileRow(icon: Icons.person_outline_rounded, label: 'Full Name', value: profile != null ? '${profile['firstName'] ?? ''} ${profile['lastName'] ?? ''}' : '—'),
                const Divider(),
                _ProfileRow(icon: Icons.mail_outline_rounded, label: 'Email Address', value: profile != null ? profile['email'] ?? '—' : '—'),
                const Divider(),
                _ProfileRow(
                  icon: Icons.call_outlined,
                  label: 'Phone Number',
                  value: (restaurant?['phone'] != null && (restaurant!['phone'] as String).trim().isNotEmpty && !(restaurant!['phone'] as String).contains('1234567890'))
                      ? (restaurant!['phone'] as String)
                      : (profile != null && profile['phoneNumber'] != null && !(profile['phoneNumber'] as String).contains('1234567890')
                          ? profile['phoneNumber']
                          : (restaurant?['phone'] ?? profile?['phoneNumber'] ?? '—')),
                ),
                const Divider(),
                const _ProfileRow(icon: Icons.badge_outlined, label: 'Designation', value: 'Owner'),
              ],
            ),
            const EmptySpace(10),
            _ProfileGroup(
              title: 'Business Information',
              children: [
                _ProfileRow(icon: Icons.storefront_outlined, label: 'Business Name', value: restaurant?['restaurantName'] as String? ?? restaurant?['name'] as String? ?? '—'),
                const Divider(),
                _ProfileRow(icon: Icons.location_on_outlined, label: 'Address', value: restaurant?['city'] as String? ?? (restaurant?['location'] as Map?)?['city'] as String? ?? '—'),
                const Divider(),
                _ProfileRow(icon: Icons.call_outlined, label: 'Business Contact', value: restaurant?['phone'] as String? ?? (restaurant?['businessInfo'] as Map?)?['phone'] as String? ?? '—'),
                const Divider(),
                _ProfileRow(icon: Icons.mail_outline_rounded, label: 'Business Email', value: restaurant?['email'] as String? ?? (restaurant?['businessInfo'] as Map?)?['email'] as String? ?? '—'),
              ],
            ),
            const EmptySpace(10),
            _BusinessServicesCard(enabledServices: session.services),
            const EmptySpace(10),
            SurfaceCard(
              child: Row(
                children: [
                  const AppIconBadge(icon: Icons.workspace_premium_outlined, color: AppColors.primary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Subscription Plan', style: TextStyle(fontSize: 10, color: AppColors.body)),
                        Text('Premium Plan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        Text('Valid till 02 Aug 2026', style: TextStyle(fontSize: 9, color: AppColors.success)),
                        Text('Access all premium features and priority support.', style: TextStyle(fontSize: 8, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  TextButton(onPressed: () => showAppMessage(context, 'Subscription plan opened.'), child: const Text('View Plan', style: TextStyle(fontSize: 9))),
                ],
              ),
            ),
            const EmptySpace(10),
            SurfaceCard(
              backgroundColor: AppColors.peachSoft,
              borderColor: AppColors.peach,
              onTap: () => showAppMessage(context, 'Referral link copied.'),
              child: const Row(
                children: [
                  AppIconBadge(icon: Icons.redeem_outlined, color: AppColors.primary),
                  SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Refer & Earn', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)), Text('Refer other restaurant owners and earn exciting rewards!', style: TextStyle(fontSize: 8, color: AppColors.body))])),
                  Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  void _showEditProfileDialog(BuildContext context, Map<String, dynamic>? profile) {
    if (profile == null) return;
    
    final firstNameCtrl = TextEditingController(text: profile['firstName'] ?? '');
    final lastNameCtrl = TextEditingController(text: profile['lastName'] ?? '');
    final phoneCtrl = TextEditingController(text: profile['phoneNumber'] ?? '');

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Edit Profile'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: firstNameCtrl,
                decoration: const InputDecoration(labelText: 'First Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: lastNameCtrl,
                decoration: const InputDecoration(labelText: 'Last Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone Number'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final session = context.read<OwnerSessionProvider>();
                final settings = context.read<SettingsProvider>();
                
                final success = await settings.updateProfile(
                  token: session.token!,
                  firstName: firstNameCtrl.text.trim(),
                  lastName: lastNameCtrl.text.trim(),
                  phoneNumber: phoneCtrl.text.trim(),
                );
                
                if (success && ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profile updated successfully')),
                  );
                } else if (ctx.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(settings.error ?? 'Failed to update profile')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }
}

class _BusinessServicesCard extends StatelessWidget {
  const _BusinessServicesCard({required this.enabledServices});

  final Set<BusinessService> enabledServices;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            'Business Services',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Column(
            children: BusinessService.values.map((service) {
              final enabled = enabledServices.contains(service);
              return Column(
                children: [
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: AppIconBadge(
                      icon: enabled
                          ? Icons.check_circle_rounded
                          : Icons.cancel_outlined,
                      color: enabled ? AppColors.success : AppColors.muted,
                      size: 34,
                      iconSize: 18,
                    ),
                    title: Text(
                      service.label,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    subtitle: Text(
                      enabled ? 'Enabled by admin' : 'Not enabled',
                      style: TextStyle(
                        fontSize: 9,
                        color: enabled ? AppColors.success : AppColors.body,
                      ),
                    ),
                  ),
                  if (service != BusinessService.values.last) const Divider(),
                ],
              );
            }).toList(growable: false),
          ),
        ),
      ],
    );
  }
}

class _ProfileGroup extends StatelessWidget {
  const _ProfileGroup({required this.title, required this.children, this.onEdit});

  final String title;
  final List<Widget> children;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6, right: 2), 
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink)),
              if (onEdit != null)
                GestureDetector(
                  onTap: onEdit,
                  child: const Text('Edit', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ),
            ],
          ),
        ),
        SurfaceCard(padding: EdgeInsets.zero, child: Column(children: children)),
      ],
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      type: MaterialType.transparency,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 2),
        leading: AppIconBadge(icon: icon, color: AppColors.primary, size: 34, iconSize: 17),
        title: Text(label, style: const TextStyle(fontSize: 9, color: AppColors.body)),
        subtitle: Text(value, style: const TextStyle(fontSize: 11, color: AppColors.ink), maxLines: 2),
        trailing: const Icon(Icons.chevron_right_rounded, size: 17, color: AppColors.body),
      ),
    );
  }
}
