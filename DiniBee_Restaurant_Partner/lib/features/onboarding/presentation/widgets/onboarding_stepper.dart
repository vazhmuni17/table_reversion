import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class OnboardingStepper extends StatelessWidget {
  final int currentStep;
  final List<int> applicableSteps;
  final ValueChanged<int>? onStepTap;

  const OnboardingStepper({
    super.key,
    required this.currentStep,
    required this.applicableSteps,
    this.onStepTap,
  });

  static const List<String> titles = [
    'Restaurant\nDetails',
    'Location',
    'Business\nInfo',
    'Operating\nHours',
    'Table\nSetup',
    'Reservation\nSettings',
    'Takeaway\nSetup',
    'Menu\nSetup',
    'Payment\nDetails',
    'Policies',
    'Team\nAccess',
    'Review &\nSubmit',
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(
          applicableSteps.length,
          (listIndex) {
            final stepIndex = applicableSteps[listIndex];
            final selected = stepIndex == currentStep;
            // A step is considered completed if its index in the applicable list is less than the current step's index in the applicable list.
            final currentListIndex = applicableSteps.indexOf(currentStep);
            final completed = currentListIndex != -1 && listIndex < currentListIndex;

            return Row(
              children: [
                InkWell(
                  onTap: () => onStepTap?.call(stepIndex),
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 78,
                    child: Column(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected || completed
                                ? AppColors.onboardingOrange
                                : Colors.white,
                            border: Border.all(
                              color: selected || completed
                                  ? AppColors.onboardingOrange
                                  : AppColors.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: completed
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 16,
                                )
                              : Text(
                                  '${stepIndex + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: selected
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          titles[stepIndex],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            color: selected
                                ? AppColors.onboardingOrange
                                : AppColors.textSecondary,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (listIndex != applicableSteps.length - 1)
                  Container(
                    width: 18,
                    height: 1,
                    color: completed ? AppColors.onboardingOrange : AppColors.border,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}