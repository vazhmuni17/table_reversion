import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../provider/onboarding_provider.dart';

class TakeawaySetupStep extends StatefulWidget {
  const TakeawaySetupStep({super.key});

  @override
  State<TakeawaySetupStep> createState() => _TakeawaySetupStepState();
}

class _TakeawaySetupStepState extends State<TakeawaySetupStep> {
  late TextEditingController preparation;
  late TextEditingController minimumOrder;
  late TextEditingController packaging;
  late TextEditingController instructions;

  @override
  void initState() {
    super.initState();

    final data = context.read<OnboardingProvider>().data;

    preparation =
        TextEditingController(text: data.preparationTime.toString());

    minimumOrder =
        TextEditingController(text: data.minimumOrderValue.toString());

    packaging =
        TextEditingController(text: data.packagingCharge.toString());

    instructions =
        TextEditingController(text: data.pickupInstructions);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final data = provider.data;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 7 of 12',
          style: TextStyle(
            color: AppColors.onboardingOrange,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Set up takeaway',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          'Configure pickup orders for your customers.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 18),

        Container(
          decoration: BoxDecoration(
            color: data.takeawayEnabled
                ? AppColors.lightGold
                : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: data.takeawayEnabled
                  ? AppColors.onboardingOrange
                  : AppColors.border,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                secondary: const CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.onboardingOrange,
                  child: Icon(
                    Icons.shopping_bag_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                title: const Text(
                  'Enable Takeaway',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                subtitle: const Text(
                  'Allow customers to order food and collect it from your restaurant.',
                  style: TextStyle(fontSize: 11),
                ),
                value: data.takeawayEnabled,
                activeThumbColor: AppColors.onboardingOrange,
                onChanged: provider.setTakeawayEnabled,
              ),
            ),
          ),
        ),

        if (data.takeawayEnabled) ...[
          const SizedBox(height: 14),

          _switch(
            'ASAP Pickup',
            'Customers can request the earliest available pickup.',
            data.asapPickupEnabled,
            (value) {
              data.asapPickupEnabled = value;
              provider.refresh();
            },
          ),

          _switch(
            'Scheduled Pickup',
            'Customers can select a future pickup time.',
            data.scheduledPickupEnabled,
            (value) {
              data.scheduledPickupEnabled = value;
              provider.refresh();
            },
          ),

          const SizedBox(height: 14),

          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth > 700
                  ? (constraints.maxWidth - 30) / 3
                  : constraints.maxWidth;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: _numberField(
                      'Average Preparation Time',
                      'Minutes',
                      preparation,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _numberField(
                      'Minimum Order Value',
                      '₹',
                      minimumOrder,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _numberField(
                      'Packaging Charge',
                      '₹',
                      packaging,
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 14),

          TextField(
            controller: instructions,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Pickup Instructions',
              hintText:
                  'Example: Please collect your order from the takeaway counter.',
            ),
          ),
        ],

        const SizedBox(height: 22),

        PrimaryButton(
          text: 'SAVE & CONTINUE',
          trailingIcon: Icons.arrow_forward,
          onPressed: () {
            data.preparationTime =
                int.tryParse(preparation.text) ?? 20;

            data.minimumOrderValue =
                double.tryParse(minimumOrder.text) ?? 0;

            data.packagingCharge =
                double.tryParse(packaging.text) ?? 0;

            data.pickupInstructions = instructions.text.trim();

            provider.nextStep();
          },
        ),
      ],
    );
  }

  Widget _switch(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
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

  Widget _numberField(
    String label,
    String suffix,
    TextEditingController controller,
  ) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
      ),
    );
  }
}