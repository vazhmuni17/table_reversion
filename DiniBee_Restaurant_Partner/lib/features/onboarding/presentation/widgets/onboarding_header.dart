import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

import 'onboarding_stepper.dart';

class OnboardingHeader extends StatelessWidget {
  final int currentStep;
  final List<int> applicableSteps;
  final VoidCallback onBack;
  final ValueChanged<int> onStepTap;

  const OnboardingHeader({
    super.key,
    required this.currentStep,
    required this.applicableSteps,
    required this.onBack,
    required this.onStepTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        12,
        10,
        12,
        10,
      ),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppColors.border,
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: IconButton(
                  onPressed: onBack,
                  tooltip: 'Go Back',
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                  icon: const Icon(
                    Icons.arrow_back,
                    color: Colors.black87,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Restaurant Onboarding',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      'Complete all steps to get your restaurant verified',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.border,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.language,
                      size: 14,
                    ),
                    SizedBox(width: 3),
                    Text('EN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OnboardingStepper(
            currentStep: currentStep,
            applicableSteps: applicableSteps,
            onStepTap: onStepTap,
          ),
        ],
      ),
    );
  }
}