import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../provider/onboarding_provider.dart';

class ReservationSettingsStep extends StatelessWidget {
  const ReservationSettingsStep({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final data = provider.data;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 6 of 12',
          style: TextStyle(
            color: AppColors.onboardingOrange,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Configure reservations',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          'Control how customers can reserve tables at your restaurant.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 18),

        _section(
          'Guest & Booking Limits',
          [
            _NumberSetting(
              title: 'Minimum guests',
              value: data.minimumGuests,
              onChanged: (value) {
                data.minimumGuests = value;
                provider.refresh();
              },
            ),
            _NumberSetting(
              title: 'Maximum guests',
              value: data.maximumGuests,
              onChanged: (value) {
                data.maximumGuests = value;
                provider.refresh();
              },
            ),
          ],
        ),

        const SizedBox(height: 14),

        _section(
          'Reservation Timing',
          [
            _DropdownSetting<int>(
              title: 'Advance booking window',
              value: data.advanceBookingDays,
              items: const {
                0: 'Same Day',
                1: '1 Day',
                7: '7 Days',
                30: '30 Days',
                90: '90 Days',
              },
              onChanged: (value) {
                data.advanceBookingDays = value;
                provider.refresh();
              },
            ),
            _DropdownSetting<int>(
              title: 'Reservation duration',
              value: data.reservationDuration,
              items: const {
                60: '60 Minutes',
                90: '90 Minutes',
                120: '120 Minutes',
              },
              onChanged: (value) {
                data.reservationDuration = value;
                provider.refresh();
              },
            ),
            _DropdownSetting<int>(
              title: 'Grace period',
              value: data.gracePeriod,
              items: const {
                10: '10 Minutes',
                15: '15 Minutes',
                20: '20 Minutes',
              },
              onChanged: (value) {
                data.gracePeriod = value;
                provider.refresh();
              },
            ),
          ],
        ),

        const SizedBox(height: 14),

        _section(
          'Customer Options',
          [
            _SwitchSetting(
              title: 'Enable Waitlist',
              subtitle:
                  'Allow customers to join a waitlist when tables are full.',
              value: data.waitlistEnabled,
              onChanged: (value) {
                data.waitlistEnabled = value;
                provider.refresh();
              },
            ),
            _SwitchSetting(
              title: 'Enable Special Requests',
              subtitle:
                  'Allow customers to add notes and special requirements.',
              value: data.specialRequestsEnabled,
              onChanged: (value) {
                data.specialRequestsEnabled = value;
                provider.refresh();
              },
            ),
            _SwitchSetting(
              title: 'Customer Table Selection',
              subtitle:
                  'Allow customers to select a specific available table.',
              value: data.customerTableSelection,
              onChanged: (value) {
                data.customerTableSelection = value;
                provider.refresh();
              },
            ),
          ],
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

  Widget _section(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _NumberSetting extends StatelessWidget {
  final String title;
  final int value;
  final ValueChanged<int> onChanged;

  const _NumberSetting({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontSize: 13)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: value > 1 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove, size: 18),
          ),
          Container(
            width: 40,
            alignment: Alignment.center,
            child: Text(
              '$value',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () => onChanged(value + 1),
            icon: const Icon(Icons.add, size: 18),
          ),
        ],
      ),
    );
  }
}

class _DropdownSetting<T> extends StatelessWidget {
  final String title;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  const _DropdownSetting({
    required this.title,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontSize: 13)),
      trailing: SizedBox(
        width: 150,
        child: DropdownButtonFormField<T>(
          initialValue: value,
          isDense: true,
          style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
          items: items.entries
              .map(
                (entry) => DropdownMenuItem<T>(
                  value: entry.key,
                  child: Text(entry.value, style: const TextStyle(fontSize: 12)),
                ),
              )
              .toList(),
          onChanged: (newValue) {
            if (newValue != null) onChanged(newValue);
          },
        ),
      ),
    );
  }
}

class _SwitchSetting extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchSetting({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      value: value,
      activeThumbColor: AppColors.onboardingOrange,
      onChanged: onChanged,
    );
  }
}