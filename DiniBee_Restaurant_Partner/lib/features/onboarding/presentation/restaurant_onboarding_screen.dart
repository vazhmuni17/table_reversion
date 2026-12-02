import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_routes.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../provider/onboarding_provider.dart';

import 'widgets/onboarding_header.dart';
import 'widgets/welcome_panel.dart';

import 'steps/restaurant_details_step.dart';
import 'steps/location_step.dart';
import 'steps/business_info_step.dart';
import 'steps/operating_hours_step.dart';
import 'steps/table_setup_step.dart';
import 'steps/reservation_settings_step.dart';
import 'steps/takeaway_setup_step.dart';
import 'steps/menu_setup_step.dart';
import 'steps/payment_details_step.dart';
import 'steps/policies_step.dart';
import 'steps/team_access_step.dart';
import 'steps/review_submit_step.dart';

class RestaurantOnboardingScreen extends StatelessWidget {
  const RestaurantOnboardingScreen({
    super.key,
  });

  Widget _getStep(int index) {
    switch (index) {
      case 0:
        return const RestaurantDetailsStep();
      case 1:
        return const LocationStep();
      case 2:
        return const BusinessInfoStep();
      case 3:
        return const OperatingHoursStep();
      case 4:
        return const TableSetupStep();
      case 5:
        return const ReservationSettingsStep();
      case 6:
        return const TakeawaySetupStep();
      case 7:
        return const MenuSetupStep();
      case 8:
        return const PaymentDetailsStep();
      case 9:
        return const PoliciesStep();
      case 10:
        return const TeamAccessStep();
      case 11:
        return const ReviewSubmitStep();
      default:
        return const RestaurantDetailsStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context, constraints) => _onboardingPanel(
            context,
            provider,
            isMobile: true,
          ),
          tablet: (context, constraints) => _onboardingPanel(
            context,
            provider,
            isMobile: false,
          ),
          desktop: (context, constraints) => Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: SingleChildScrollView(
                    child: WelcomePanel(
                      onRegisterTap: () => provider.goToStep(0),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _onboardingPanel(
                    context,
                    provider,
                    isMobile: false,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _onboardingPanel(
    BuildContext context,
    OnboardingProvider provider, {
    required bool isMobile,
  }) {
    final borderRadius = BorderRadius.circular(isMobile ? 18 : 26);

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 25,
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            OnboardingHeader(
              currentStep: provider.currentStep,
              applicableSteps: provider.applicableSteps,
              onBack: () {
                if (provider.currentStep > 0) {
                  provider.previousStep();
                } else if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Navigator.of(context).pushReplacementNamed(AppRoutes.welcome);
                }
              },
              onStepTap: (index) {
                provider.goToStep(index);
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isMobile ? 16 : 28),
                physics: const BouncingScrollPhysics(),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: KeyedSubtree(
                    key: ValueKey(provider.currentStep),
                    child: _getStep(provider.currentStep),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
