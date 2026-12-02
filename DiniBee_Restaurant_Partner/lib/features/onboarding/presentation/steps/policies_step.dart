import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../provider/onboarding_provider.dart';

class PoliciesStep extends StatefulWidget {
  const PoliciesStep({super.key});

  @override
  State<PoliciesStep> createState() => _PoliciesStepState();
}

class _PoliciesStepState extends State<PoliciesStep> {
  late TextEditingController cancellation;
  late TextEditingController noShow;
  late TextEditingController lateArrival;
  late TextEditingController takeawayCancellation;
  late TextEditingController refund;

  @override
  void initState() {
    super.initState();

    final data = context.read<OnboardingProvider>().data;

    cancellation =
        TextEditingController(text: data.cancellationPolicy);

    noShow = TextEditingController(text: data.noShowPolicy);

    lateArrival =
        TextEditingController(text: data.lateArrivalPolicy);

    takeawayCancellation =
        TextEditingController(text: data.takeawayCancellationPolicy);

    refund = TextEditingController(text: data.refundPolicy);
  }

  final formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final provider = context.read<OnboardingProvider>();

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 10 of 12',
            style: TextStyle(
              color: AppColors.onboardingOrange,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 7),

          const Text(
            'Restaurant Policies',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 5),

          const Text(
            'Define clear reservation and takeaway policies for your customers.',
            style: TextStyle(color: AppColors.textSecondary),
          ),

          const SizedBox(height: 25),

          _policySection(
            icon: Icons.table_restaurant_outlined,
            title: 'Reservation Policies',
            children: [
              _field(
                'Cancellation Policy *',
                'Example: Free cancellation up to 2 hours before reservation.',
                cancellation,
                required: true,
              ),
              _field(
                'No-show Policy',
                'Describe what happens when a customer does not arrive.',
                noShow,
              ),
              _field(
                'Late Arrival Policy',
                'Example: Tables are held for a maximum of 15 minutes.',
                lateArrival,
              ),
            ],
          ),

          const SizedBox(height: 20),

          _policySection(
            icon: Icons.shopping_bag_outlined,
            title: 'Takeaway Policies',
            children: [
              _field(
                'Takeaway Cancellation',
                'Define when a takeaway order can be cancelled.',
                takeawayCancellation,
              ),
              _field(
                'Refund Policy *',
                'Explain your takeaway refund conditions.',
                refund,
                required: true,
              ),
            ],
          ),

          const SizedBox(height: 28),

          PrimaryButton(
            text: 'SAVE & CONTINUE',
            trailingIcon: Icons.arrow_forward,
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;

              final data = provider.data;

              data.cancellationPolicy = cancellation.text.trim();
              data.noShowPolicy = noShow.text.trim();
              data.lateArrivalPolicy = lateArrival.text.trim();

              data.takeawayCancellationPolicy =
                  takeawayCancellation.text.trim();

              data.refundPolicy = refund.text.trim();

              provider.nextStep();
            },
          ),
        ],
      ),
    );
  }

  Widget _policySection({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(15),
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
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _field(
    String title,
    String hint,
    TextEditingController controller,
    {bool required = false}
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: controller,
        maxLines: 3,
        decoration: InputDecoration(
          labelText: title,
          hintText: hint,
          alignLabelWithHint: true,
        ),
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return 'This policy is required';
          }
          return null;
        },
      ),
    );
  }
}