import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/business_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../features/session/state/owner_session_provider.dart';
import '../../provider/onboarding_provider.dart';

class ReviewSubmitStep extends StatefulWidget {
  const ReviewSubmitStep({super.key});

  @override
  State<ReviewSubmitStep> createState() => _ReviewSubmitStepState();
}

class _ReviewSubmitStepState extends State<ReviewSubmitStep> {
  bool accepted = false;
  bool submitting = false;

 Future<void> _submit() async {
  final provider = context.read<OnboardingProvider>();

  if (submitting) return;
  try { provider.data.validateSubmission(); } catch (error) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    return;
  }
  // 1. Validate selected business services
  if (!provider.validateBusinessServices()) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Please select at least one business service.',
        ),
      ),
    );
    return;
  }

  setState(() => submitting = true);

  try {
    final sessionProvider = context.read<OwnerSessionProvider>();

    // 2. Get or create owner JWT
    String? token = sessionProvider.token;


    if (token == null || token.trim().isEmpty) {
      // No session yet – register the owner using email + password from Step 1.
      final email = provider.data.email.trim();
      final password = provider.data.password;

      if (email.isEmpty || password.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Restaurant email and password are required. '
              'Please go back to Step 1 and fill them in.',
            ),
          ),
        );
        return;
      }

      // Split restaurant name as first/last name for owner account.
      final nameParts = provider.data.restaurantName.trim().split(' ');
      final firstName = nameParts.isNotEmpty ? nameParts.first : 'Owner';
      final lastName = nameParts.length > 1
          ? nameParts.sublist(1).join(' ')
          : 'Account';

      final session = await sessionProvider.registerOwner(
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
        phoneNumber: provider.data.phone.trim().isEmpty
            ? null
            : provider.data.phone.trim(),
      );

      if (!mounted) return;

      if (session == null) {
        final err = sessionProvider.lastError;
        final errorString = err?.toString() ?? '';
        
        if (errorString.toLowerCase().contains('already exists') || errorString.contains('409')) {
          // Attempt to login instead
          final authSession = await sessionProvider.authenticate(
            identifier: email,
            password: password,
          );
          
          if (!mounted) return;
          
          if (authSession != null) {
            token = authSession.token;
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  sessionProvider.lastError?.toString() ?? 
                  'Login failed. Please check your password.',
                ),
              ),
            );
            return;
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                errorString.isEmpty
                    ? 'Account registration failed. Please check your email and password.'
                    : errorString,
              ),
            ),
          );
          return;
        }
      } else {
        token = session.token;
      }
    }

    // 3. Give JWT to onboarding provider
    provider.setToken(token);


    // 5. Save ALL onboarding steps then submit for verification.
    //    saveAllAndSubmit() persists location, business info, hours,
    //    services, policies, team access etc. before calling POST /submit.
    final submitted = await provider.saveAllAndSubmit();

    if (!mounted) return;

    if (submitted) {
      await sessionProvider.refreshSession();
      if (mounted) _showSuccess();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ??
                'Submission failed. Please ensure all required fields are completed.',
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  } catch (error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Restaurant submission failed: $error',
        ),
      ),
    );
  } finally {
    if (mounted) {
      setState(() => submitting = false);
    }
  }
}

  void _showSuccess() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          content: SizedBox(
            width: 430,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 42,
                  backgroundColor: Color(0xFFEAF7EC),
                  child: Icon(
                    Icons.check_circle,
                    size: 55,
                    color: Colors.green,
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Restaurant Submitted!',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Your restaurant is under review. Our team will verify your information and notify you once your restaurant is approved.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: const Text(
                    '● Verification Pending',
                    style: TextStyle(
                      color: Color(0xFFFF3D00),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        AppRoutes.welcome,
                        (route) => false,
                      );
                    },
                    child: const Text('DONE'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final data = provider.data;

    final totalMenuItems = data.menuCategories.fold<int>(
      0,
      (total, category) => total + category.items.length,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 12 of 12',
          style: TextStyle(
            color: AppColors.onboardingOrange,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 7),

        const Text(
          'Review your restaurant',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 5),

        const Text(
          'Check your information before submitting it for verification.',
          style: TextStyle(color: AppColors.textSecondary),
        ),

        const SizedBox(height: 25),

        _section(
          icon: Icons.storefront_outlined,
          title: 'Restaurant',
          step: 0,
          provider: provider,
          children: [
            _row('Name', data.restaurantName),
            _row('Restaurant Type', data.restaurantType),
            _row('Cuisine', data.cuisineType),
            _row('Phone', data.phone),
            _row('Email', data.email),
          ],
        ),

        _section(
          icon: Icons.business_center_outlined,
          title: 'Business Services',
          step: 0,
          provider: provider,
          children: BusinessService.values
              .map(
                (service) => _row(
                  service.label,
                  data.selectedServices.contains(service)
                      ? 'Enabled'
                      : 'Not enabled',
                ),
              )
              .toList(),
        ),

        _section(
          icon: Icons.location_on_outlined,
          title: 'Location',
          step: 1,
          provider: provider,
          children: [
            _row('Address', data.addressLine1),
            _row('City', data.city),
            _row('State', data.state),
            _row('Postal Code', data.postalCode),
          ],
        ),

        _section(
          icon: Icons.business_outlined,
          title: 'Business Information',
          step: 2,
          provider: provider,
          children: [
            _row('Legal Name', data.businessName),
            _row('GST Number', data.gstNumber),
            _row('PAN Number', data.panNumber),
            _row('FSSAI', data.fssaiNumber),
          ],
        ),

        _section(
          icon: Icons.schedule,
          title: 'Operations',
          step: 3,
          provider: provider,
          children: [
            _row(
              'Open Days',
              '${data.operatingHours.values.where((e) => e.isOpen).length} days/week',
            ),
            _row('Tables', '${data.tables.length}'),
            _row(
              'Reservation Duration',
              '${data.reservationDuration} minutes',
            ),
            _row(
              'Takeaway',
              data.selectedServices.contains(BusinessService.takeaway)
                  ? 'Enabled'
                  : 'Not enabled',
            ),
          ],
        ),

        _section(
          icon: Icons.restaurant_menu,
          title: 'Menu',
          step: 7,
          provider: provider,
          children: [
            _row(
              'Categories',
              '${data.menuCategories.length}',
            ),
            _row('Menu Items', '$totalMenuItems'),
          ],
        ),

        _section(
          icon: Icons.account_balance_outlined,
          title: 'Payment',
          step: 8,
          provider: provider,
          children: [
            _row('Bank', data.bankName),
            _row('Account Holder', data.accountHolderName),
            _row('IFSC', data.ifscCode),
            _row('Payout', data.payoutSchedule),
          ],
        ),

        _section(
          icon: Icons.groups_outlined,
          title: 'Team',
          step: 10,
          provider: provider,
          children: [
            _row(
              'Team Members',
              '${data.staff.length}',
            ),
          ],
        ),

        const SizedBox(height: 10),

        Container(
          decoration: BoxDecoration(
            color: AppColors.lightGold,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: AppColors.onboardingOrange.withValues(alpha: .4),
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.onboardingOrange,
                value: accepted,
                title: const Text(
                  'I confirm that the information provided is correct.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'I agree to DiniBee Restaurant Partner terms, policies and verification requirements.',
                ),
                onChanged: (value) {
                  setState(() => accepted = value ?? false);
                },
              ),
            ),
          ),
        ),

        const SizedBox(height: 25),

        PrimaryButton(
          text: submitting
              ? 'SUBMITTING...'
              : 'SUBMIT FOR VERIFICATION',
          loading: submitting,
          trailingIcon: Icons.verified_outlined,
          onPressed: accepted && !submitting ? _submit : null,
        ),
      ],
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required int step,
    required OnboardingProvider provider,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.lightGold,
                child: Icon(icon, color: AppColors.onboardingOrange),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              TextButton.icon(
                onPressed: () => provider.goToStep(step),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit'),
              ),
            ],
          ),

          const Divider(height: 25),

          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    final display = value.trim().isEmpty ? 'Not provided' : value;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 180,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              display,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
