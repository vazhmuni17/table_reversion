import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/restaurant_onboarding_model.dart';
import '../../provider/onboarding_provider.dart';

class OperatingHoursStep extends StatelessWidget {
  const OperatingHoursStep({super.key});

  static const List<String> timeOptions = [
    '06:00 AM',
    '07:00 AM',
    '08:00 AM',
    '09:00 AM',
    '10:00 AM',
    '11:00 AM',
    '12:00 PM',
    '01:00 PM',
    '02:00 PM',
    '03:00 PM',
    '04:00 PM',
    '05:00 PM',
    '06:00 PM',
    '07:00 PM',
    '08:00 PM',
    '09:00 PM',
    '10:00 PM',
    '11:00 PM',
    '11:30 PM',
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final hours = provider.data.operatingHours;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  const Text(
                    'Weekly Schedule',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      final monday = hours['Monday'];
                      if (monday == null) return;

                      for (final hour in hours.values) {
                        hour.isOpen = monday.isOpen;
                        hour.openingTime = monday.openingTime;
                        hour.closingTime = monday.closingTime;
                      }

                      provider.refresh();
                    },
                    icon: const Icon(Icons.copy_outlined, size: 14),
                    label: const Text('Apply Monday to all', style: TextStyle(fontSize: 11)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...hours.values.map(
                (hour) => _DayRow(
                  hour: hour,
                  timeOptions: timeOptions,
                  onChanged: provider.refresh,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          text: 'SAVE & CONTINUE',
          trailingIcon: Icons.arrow_forward,
          onPressed: provider.nextStep,
        ),
      ],
    );
  }

  Widget _title() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Step 4 of 12',
          style: TextStyle(
            color: AppColors.onboardingOrange,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Set your opening hours',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Configure when customers can visit or place reservations.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  final OperatingHour hour;
  final List<String> timeOptions;
  final VoidCallback onChanged;

  const _DayRow({
    required this.hour,
    required this.timeOptions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: hour.isOpen ? AppColors.background : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hour.isOpen ? AppColors.onboardingOrange.withValues(alpha: 0.3) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                hour.day,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: hour.isOpen ? AppColors.textPrimary : Colors.grey.shade600,
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: hour.isOpen ? Colors.green.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      hour.isOpen ? 'Open' : 'Closed',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: hour.isOpen ? Colors.green.shade700 : Colors.grey.shade600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Switch(
                    value: hour.isOpen,
                    activeThumbColor: AppColors.onboardingOrange,
                    onChanged: (value) {
                      hour.isOpen = value;
                      onChanged();
                    },
                  ),
                ],
              ),
            ],
          ),
          if (hour.isOpen) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _TimeDropdown(
                    value: hour.openingTime,
                    items: timeOptions,
                    onChanged: (value) {
                      hour.openingTime = value;
                      onChanged();
                    },
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    'to',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: _TimeDropdown(
                    value: hour.closingTime,
                    items: timeOptions,
                    onChanged: (value) {
                      hour.closingTime = value;
                      onChanged();
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TimeDropdown extends StatelessWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const _TimeDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: items.contains(value) ? value : items.first,
      isExpanded: true,
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        prefixIcon: const Icon(Icons.access_time, size: 14, color: AppColors.onboardingOrange),
      ),
      style: const TextStyle(
        fontSize: 11,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w500,
      ),
      items: items
          .map(
            (time) => DropdownMenuItem(
              value: time,
              child: Text(
                time,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
            ),
          )
          .toList(),
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}