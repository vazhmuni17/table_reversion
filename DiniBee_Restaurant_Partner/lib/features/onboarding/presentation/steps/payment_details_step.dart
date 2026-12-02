import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/upload_field.dart';
import '../../provider/onboarding_provider.dart';

class PaymentDetailsStep extends StatefulWidget {
  const PaymentDetailsStep({super.key});

  @override
  State<PaymentDetailsStep> createState() => _PaymentDetailsStepState();
}

class _PaymentDetailsStepState extends State<PaymentDetailsStep> {
  final formKey = GlobalKey<FormState>();

  late TextEditingController holder;
  late TextEditingController bank;
  late TextEditingController account;
  late TextEditingController ifsc;
  late TextEditingController upi;

  String? bankProof;

  @override
  void initState() {
    super.initState();

    final data = context.read<OnboardingProvider>().data;

    holder = TextEditingController(text: data.accountHolderName);
    bank = TextEditingController(text: data.bankName);
    account = TextEditingController(text: data.accountNumber);
    ifsc = TextEditingController(text: data.ifscCode);
    upi = TextEditingController(text: data.upiId);
  }

  Future<void> _pickProof() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );

    if (result != null) {
      setState(() => bankProof = result.files.single.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final data = provider.data;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 9 of 12',
            style: TextStyle(
              color: AppColors.onboardingOrange,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Payment & Bank Details',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 4),

          const Text(
            'Add the account where your restaurant payouts should be deposited.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),

          const SizedBox(height: 18),

          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth > 520
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: AppTextField(
                      label: 'Account Holder Name',
                      hint: 'Enter account holder name',
                      controller: holder,
                      required: true,
                      validator: (v) => v == null || v.trim().isEmpty ? 'Account holder name is required' : null,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: AppTextField(
                      label: 'Bank Name',
                      hint: 'Enter bank name',
                      controller: bank,
                      required: true,
                      validator: (v) => v == null || v.trim().isEmpty ? 'Bank name is required' : null,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: AppTextField(
                      label: 'Account Number',
                      hint: 'Enter account number',
                      controller: account,
                      keyboardType: TextInputType.number,
                      required: true,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Account number is required';
                        if (v.trim().length < 8) return 'Enter a valid account number';
                        return null;
                      },
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: AppTextField(
                      label: 'IFSC Code',
                      hint: 'Example: SBIN0001234',
                      controller: ifsc,
                      required: true,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'IFSC code is required';
                        if (!RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$', caseSensitive: false).hasMatch(v.trim())) {
                          return 'Enter a valid 11-digit IFSC code (e.g. SBIN0001234)';
                        }
                        return null;
                      },
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: AppTextField(
                      label: 'UPI ID',
                      hint: 'restaurant@upi',
                      controller: upi,
                      validator: (v) {
                        if (v != null && v.trim().isNotEmpty && !v.contains('@')) {
                          return 'Enter a valid UPI ID (e.g. name@bank)';
                        }
                        return null;
                      },
                    ),
                  ),

                  SizedBox(
                    width: width,
                    child: DropdownButtonFormField<String>(
                      initialValue: data.payoutSchedule,
                      decoration: const InputDecoration(
                        labelText: 'Payout Schedule',
                      ),
                      style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                      items: const [
                        DropdownMenuItem(
                          value: 'Daily',
                          child: Text('Daily', style: TextStyle(fontSize: 12)),
                        ),
                        DropdownMenuItem(
                          value: 'Weekly',
                          child: Text('Weekly', style: TextStyle(fontSize: 12)),
                        ),
                        DropdownMenuItem(
                          value: 'Monthly',
                          child: Text('Monthly', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          data.payoutSchedule = value;
                          provider.refresh();
                        }
                      },
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 16),

          UploadField(
            label: 'Cancelled Cheque / Bank Proof *',
            title: 'Upload Bank Proof',
            description: 'JPG, PNG or PDF',
            selectedFileName: bankProof,
            onTap: _pickProof,
          ),

          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.lightGold,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_outline, color: AppColors.darkGold, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your banking information is securely stored and is used only for restaurant payouts.',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          PrimaryButton(
            text: 'SAVE & CONTINUE',
            trailingIcon: Icons.arrow_forward,
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;

              data.accountHolderName = holder.text.trim();
              data.bankName = bank.text.trim();
              data.accountNumber = account.text.trim();
              data.ifscCode = ifsc.text.trim();
              data.upiId = upi.text.trim();

              provider.nextStep();
            },
          ),
        ],
      ),
    );
  }
}