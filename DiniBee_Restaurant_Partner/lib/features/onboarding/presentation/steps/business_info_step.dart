import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../models/restaurant_onboarding_model.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/upload_field.dart';
import '../../provider/onboarding_provider.dart';

class BusinessInfoStep extends StatefulWidget {
  const BusinessInfoStep({super.key});

  @override
  State<BusinessInfoStep> createState() => _BusinessInfoStepState();
}

class _BusinessInfoStepState extends State<BusinessInfoStep> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _businessName;
  late final TextEditingController _registrationNumber;
  late final TextEditingController _gstNumber;
  late final TextEditingController _panNumber;
  late final TextEditingController _fssaiNumber;

  @override
  void initState() {
    super.initState();
    final data = context.read<OnboardingProvider>().data;

    _businessName = TextEditingController(text: data.businessName);
    _registrationNumber = TextEditingController(text: data.registrationNumber);
    _gstNumber = TextEditingController(text: data.gstNumber);
    _panNumber = TextEditingController(text: data.panNumber);
    _fssaiNumber = TextEditingController(text: data.fssaiNumber);
  }

  @override
  void dispose() {
    _businessName.dispose();
    _registrationNumber.dispose();
    _gstNumber.dispose();
    _panNumber.dispose();
    _fssaiNumber.dispose();
    super.dispose();
  }

  Future<void> _pickDocument(String type) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom,
      allowedExtensions: ['pdf','jpg','jpeg','png'], withData: true);
    if (result == null || result.files.isEmpty || !mounted) return;
    final file = result.files.single;
    if (file.bytes == null || file.bytes!.isEmpty || file.bytes!.length > 5 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a document up to 5 MB.')));
      return;
    }
    final provider = context.read<OnboardingProvider>();
    provider.data.uploads[type] = OnboardingUpload(file.name, file.bytes!);
    if (type == 'BUSINESS_REGISTRATION') provider.data.registrationDocument = file.name;
    if (type == 'FSSAI') provider.data.fssaiDocument = file.name;
    provider.refresh();
  }

  void _save(OnboardingProvider provider) {
    if (_formKey.currentState?.validate() ?? false) {
      provider.data.businessName = _businessName.text.trim();
      provider.data.registrationNumber = _registrationNumber.text.trim();
      provider.data.gstNumber = _gstNumber.text.trim();
      provider.data.panNumber = _panNumber.text.trim();
      provider.data.fssaiNumber = _fssaiNumber.text.trim();

      provider.nextStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final data = provider.data;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 520;

        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Step 3 of 12',
                style: TextStyle(
                  color: AppColors.onboardingOrange,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Business & Legal Verification',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Provide your legal entity details and official license certificates.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 18),

              AppTextField(
                controller: _businessName,
                label: 'Legal Entity / Business Name',
                hint: 'e.g. Golden Fork Hospitality Pvt Ltd',
                required: true,
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Please enter legal business name'
                    : null,
              ),
              const SizedBox(height: 12),

              if (isMobile) ...[
                AppTextField(
                  controller: _registrationNumber,
                  label: 'Business Registration Number',
                  hint: 'e.g. CIN / Reg No.',
                  required: true,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter a registration number' : null,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _gstNumber,
                  label: 'GSTIN Number',
                  hint: 'e.g. 29AAAAA0000A1Z5',
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null; // GST is optional if not required
                    final val = v.trim().toUpperCase();
                    if (val.length != 15) {
                      return 'GSTIN must be exactly 15 characters';
                    }
                    if (!RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][A-Z0-9]Z[A-Z0-9]$').hasMatch(val)) {
                      return 'Invalid GSTIN format (e.g. 29AAAAA0000A1Z5)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _panNumber,
                  label: 'PAN Card Number',
                  hint: 'e.g. ABCDE1234F',
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null; // PAN is optional if not required
                    final val = v.trim().toUpperCase();
                    if (val.length != 10) {
                      return 'PAN must be exactly 10 characters';
                    }
                    if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(val)) {
                      return 'Invalid PAN format (e.g. ABCDE1234F)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _fssaiNumber,
                  label: 'FSSAI License Number',
                  hint: '14-digit FSSAI License No.',
                  required: true,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Please enter FSSAI license number';
                    }
                    if (v.replaceAll(RegExp(r'\D'), '').length != 14) {
                      return 'FSSAI License must be 14 digits';
                    }
                    return null;
                  },
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _registrationNumber,
                        label: 'Business Registration Number',
                        hint: 'e.g. CIN / Reg No.',
                  required: true,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter a registration number' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        controller: _gstNumber,
                        label: 'GSTIN Number',
                        hint: 'e.g. 29AAAAA0000A1Z5',
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return null; // GST is optional if not required
                          final val = v.trim().toUpperCase();
                          if (val.length != 15) {
                            return 'GSTIN must be exactly 15 characters';
                          }
                          if (!RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][A-Z0-9]Z[A-Z0-9]$').hasMatch(val)) {
                            return 'Invalid GSTIN format (e.g. 29AAAAA0000A1Z5)';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _panNumber,
                        label: 'PAN Card Number',
                        hint: 'e.g. ABCDE1234F',
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return null; // PAN is optional if not required
                          final val = v.trim().toUpperCase();
                          if (val.length != 10) {
                            return 'PAN must be exactly 10 characters';
                          }
                          if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(val)) {
                            return 'Invalid PAN format (e.g. ABCDE1234F)';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        controller: _fssaiNumber,
                        label: 'FSSAI License Number',
                        hint: '14-digit FSSAI License No.',
                        required: true,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Please enter FSSAI license number';
                          }
                          if (v.replaceAll(RegExp(r'\D'), '').length != 14) {
                            return 'FSSAI License must be 14 digits';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),

              const Text(
                'Compliance Documents (Optional for Review)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),

              if (isMobile) ...[
                UploadField(
                  label: 'Business Registration Certificate',
                  title: 'Upload Registration Doc',
                  description: 'PDF, JPG or PNG up to 5MB',
                  selectedFileName: data.registrationDocument,
                  onTap: () => _pickDocument('BUSINESS_REGISTRATION'),
                ),
                const SizedBox(height: 12),
                UploadField(
                  label: 'FSSAI License Document',
                  title: 'Upload FSSAI License',
                  description: 'PDF, JPG or PNG up to 5MB',
                  selectedFileName: data.fssaiDocument,
                  onTap: () => _pickDocument('FSSAI'),
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: UploadField(
                        label: 'Business Registration Certificate',
                        title: 'Upload Registration Doc',
                        description: 'PDF, JPG or PNG up to 5MB',
                        selectedFileName: data.registrationDocument,
                        onTap: () => _pickDocument('BUSINESS_REGISTRATION'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: UploadField(
                        label: 'FSSAI License Document',
                        title: 'Upload FSSAI License',
                        description: 'PDF, JPG or PNG up to 5MB',
                        selectedFileName: data.fssaiDocument,
                        onTap: () => _pickDocument('FSSAI'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),

              PrimaryButton(
                text: 'SAVE & CONTINUE',
                trailingIcon: Icons.arrow_forward,
                onPressed: () => _save(provider),
              ),
            ],
          ),
        );
      },
    );
  }
}
