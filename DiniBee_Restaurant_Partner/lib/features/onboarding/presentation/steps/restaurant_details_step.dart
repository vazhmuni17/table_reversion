import '../../models/restaurant_onboarding_model.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/business_service.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/selection_card.dart';
import '../../../../core/widgets/upload_field.dart';

import '../../provider/onboarding_provider.dart';

class RestaurantDetailsStep
    extends StatefulWidget {

  const RestaurantDetailsStep({
    super.key,
  });

  @override
  State<RestaurantDetailsStep>
      createState() =>
          _RestaurantDetailsStepState();
}

class _RestaurantDetailsStepState
    extends State<RestaurantDetailsStep> {

  final formKey =
      GlobalKey<FormState>();

  final restaurantName =
      TextEditingController();

  final description =
      TextEditingController();

  final phone =
      TextEditingController();

  final email =
      TextEditingController();

  final website =
      TextEditingController();

  final password =
      TextEditingController();

  final confirmPassword =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    final data = context.read<OnboardingProvider>().data;
    restaurantName.text = data.restaurantName;
    description.text = data.description;
    phone.text = data.phone;
    email.text = data.email;
    website.text = data.website;
    password.text = data.password;
    confirmPassword.text = data.confirmPassword;
  }

  final restaurantTypes = [
    'Fine Dining',
    'Casual Dining',
    'Café',
    'Fast Food',
    'Bakery',
    'Bar & Grill',
    'Other',
  ];

  final cuisines = [
    'Indian',
    'Italian',
    'Chinese',
    'Continental',
    'South Indian',
    'North Indian',
    'Multi-Cuisine',
  ];

  String? _getFileName(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('data:')) {
      return 'Image Selected';
    }
    return path.split('/').last.split(r'\').last;
  }

  Future<void> _pickLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return;
    }

    final file = result.files.single;
    if (file.bytes == null || file.bytes!.isEmpty || file.bytes!.length > 5 * 1024 * 1024) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a JPG or PNG image up to 5 MB.')));
      return;
    }
    if (mounted) {
      final provider = context.read<OnboardingProvider>();
      provider.data.uploads['LOGO'] = OnboardingUpload(file.name, file.bytes!);
      provider.setLogo(file.name);
    }
  }

  Future<void> _pickCoverImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['jpg','jpeg','png'], withData: true);
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.bytes == null || file.bytes!.isEmpty || file.bytes!.length > 5 * 1024 * 1024) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a JPG or PNG image up to 5 MB.')));
      return;
    }
    if (mounted) {
      final provider = context.read<OnboardingProvider>();
      provider.data.uploads['COVER_IMAGE'] = OnboardingUpload(file.name, file.bytes!);
      provider.setCoverImage(file.name);
    }
  }

  void _continue() {
    final provider = context.read<OnboardingProvider>();
    final formValid = formKey.currentState?.validate() ?? false;
    final servicesValid = provider.validateBusinessServices();

    if (!formValid || !servicesValid) {
      return;
    }

    provider.data.restaurantName =
        restaurantName.text.trim();

    provider.data.description =
        description.text.trim();

    provider.data.phone =
        phone.text.trim();

    provider.data.email =
        email.text.trim();

    provider.data.website =
        website.text.trim();

    provider.data.password =
        password.text;

    provider.data.confirmPassword =
        confirmPassword.text;

    provider.nextStep();
  }

  @override
  Widget build(BuildContext context) {
    final provider =
        context.watch<
            OnboardingProvider>();

    return Form(
      key: formKey,

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Text(
            'Step 1 of 12',

            style: TextStyle(
              color:
                  Color(0xFFFF3D00),

              fontWeight:
                  FontWeight.w700,
            ),
          ),

          const SizedBox(height: 7),

          const Text(
            'Tell us about your restaurant',

            style: TextStyle(
              fontSize: 24,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(height: 4),

          const Text(
            'Add your basic restaurant information.',

            style: TextStyle(
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 25),

          LayoutBuilder(
            builder:
                (context, constraints) {

              final desktop =
                  constraints.maxWidth >
                      700;

              final width = desktop
                  ? (constraints.maxWidth -
                          20) /
                      2
                  : constraints.maxWidth;

              return Wrap(
                spacing: 20,
                runSpacing: 20,

                children: [
                  SizedBox(
                    width: width,

                    child: AppTextField(
                      label:
                          'Restaurant Name',
                      hint:
                          'Enter restaurant name',

                      required: true,

                      controller:
                          restaurantName,

                      prefixIcon:
                          Icons.store_outlined,

                      validator:
                          (value) {
                        if (value ==
                                null ||
                            value
                                .trim()
                                .isEmpty) {
                          return 'Restaurant name is required';
                        }

                        return null;
                      },
                    ),
                  ),

                  SizedBox(
                    width: width,

                    child: UploadField(
                      label:
                          'Restaurant Logo *',

                      title:
                          'Upload Logo',

                      description:
                          'JPG, PNG (Max. 2MB)',

                      selectedFileName:
                          _getFileName(provider.data.logoPath),

                      onTap:
                          _pickLogo,
                    ),
                  ),

                  SizedBox(
                    width: width,

                    child: UploadField(
                      label:
                          'Restaurant Cover Image *',

                      title:
                          'Upload Cover Image',

                      description:
                          'JPG, PNG Recommended 1200x400',

                      selectedFileName:
                          _getFileName(provider.data.coverImagePath),

                      onTap:
                          _pickCoverImage,
                    ),
                  ),

                  SizedBox(
                    width: width,

                    child: AppTextField(
                      label:
                          'Restaurant Description',

                      hint:
                          'Describe your restaurant, ambience and specialties...',

                      controller:
                          description,

                      required: true,

                      maxLines: 4,

                      validator:
                          (value) {
                        if (value ==
                                null ||
                            value
                                .trim()
                                .isEmpty) {
                          return 'Description is required';
                        }

                        return null;
                      },
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 22),

          LayoutBuilder(
            builder:
                (context, constraints) {

              final desktop =
                  constraints.maxWidth >
                      750;

              final width = desktop
                  ? (constraints.maxWidth -
                          32) /
                      3
                  : constraints.maxWidth;

              return Wrap(
                spacing: 16,
                runSpacing: 16,

                children: [
                  SizedBox(
                    width: width,

                    child: AppTextField(
                      label:
                          'Phone Number',

                      hint:
                          'Enter phone number',

                      controller:
                          phone,

                      prefixIcon:
                          Icons.phone_outlined,

                      keyboardType:
                          TextInputType.phone,

                      required: true,

                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Phone number is required';
                        }
                        final cleanPhone = value.replaceAll(RegExp(r'\D'), '');
                        if (cleanPhone.length < 10) {
                          return 'Enter a valid 10-digit phone number';
                        }
                        return null;
                      },
                    ),
                  ),

                  SizedBox(
                    width: width,

                    child: AppTextField(
                      label:
                          'Email Address',

                      hint:
                          'Enter email address',

                      controller:
                          email,

                      prefixIcon:
                          Icons.email_outlined,

                      keyboardType:
                          TextInputType
                              .emailAddress,

                      required: true,

                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Email address is required';
                        }
                        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) {
                          return 'Enter a valid email address';
                        }
                        return null;
                      },
                    ),
                  ),

                  SizedBox(
                    width: width,

                    child: AppTextField(
                      label: 'Website',

                      hint:
                          'Enter website (optional)',

                      controller:
                          website,

                      prefixIcon:
                          Icons.language,
                    ),
                  ),

                  SizedBox(
                    width: width,

                    child: AppTextField(
                      label: 'Account Password *',

                      hint:
                          'Create password (min 8 chars)',

                      controller:
                          password,

                      obscureText:
                          _obscurePassword,

                      prefixIcon:
                          Icons.lock_outline,

                      required: true,

                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),

                      validator: (value) {
                        if (value == null || value.trim().length < 8) {
                          return 'Password must be at least 8 characters';
                        }
                        return null;
                      },
                    ),
                  ),

                  SizedBox(
                    width: width,

                    child: AppTextField(
                      label: 'Confirm Password *',

                      hint:
                          'Re-enter your password',

                      controller:
                          confirmPassword,

                      obscureText:
                          _obscureConfirmPassword,

                      prefixIcon:
                          Icons.lock_clock_outlined,

                      required: true,

                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () => setState(
                          () => _obscureConfirmPassword = !_obscureConfirmPassword,
                        ),
                      ),

                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please confirm your password';
                        }
                        if (value != password.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 28),

          const Text(
            'Business Services *',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 4),

          const Text(
            'Select the service options your business provides (Choose any option or select All).',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),

          const SizedBox(height: 14),

          _BusinessServiceCard(
            title: BusinessService.takeaway.label,
            subtitle: BusinessService.takeaway.description,
            icon: Icons.shopping_bag_outlined,
            selected: provider.isBusinessServiceSelected(BusinessService.takeaway),
            onTap: () => provider.toggleBusinessService(BusinessService.takeaway),
          ),

          const SizedBox(height: 10),

          _BusinessServiceCard(
            title: BusinessService.dineIn.label,
            subtitle: BusinessService.dineIn.description,
            icon: Icons.restaurant_outlined,
            selected: provider.isBusinessServiceSelected(BusinessService.dineIn),
            onTap: () => provider.toggleBusinessService(BusinessService.dineIn),
          ),

          const SizedBox(height: 10),

          _BusinessServiceCard(
            title: BusinessService.diniTicket.label,
            subtitle: BusinessService.diniTicket.description,
            icon: Icons.confirmation_number_outlined,
            selected: provider.isBusinessServiceSelected(BusinessService.diniTicket),
            onTap: () => provider.toggleBusinessService(BusinessService.diniTicket),
          ),

          const SizedBox(height: 10),

          _BusinessServiceCard(
            title: 'All Services (Full Suite)',
            subtitle: 'Enable Restaurant, Takeaway, and DiniTicket together.',
            icon: Icons.stars_rounded,
            badge: 'ALL IN ONE',
            isGoldAccent: true,
            selected: provider.isAllServicesSelected,
            onTap: () => provider.toggleAllBusinessServices(),
          ),

          if (provider.businessServicesError != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                provider.businessServicesError!,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

          const SizedBox(height: 22),

          const Text(
            'Restaurant Type *',

            style: TextStyle(
              fontWeight:
                  FontWeight.w600,
            ),
          ),

          const SizedBox(height: 10),

          LayoutBuilder(
            builder:
                (context, constraints) {

              return GridView.builder(
                shrinkWrap: true,

                physics:
                    const NeverScrollableScrollPhysics(),

                itemCount:
                    restaurantTypes.length,

                gridDelegate:
                    SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:
                      constraints.maxWidth >
                              700
                          ? 3
                          : 2,

                  mainAxisExtent: 50,

                  mainAxisSpacing: 10,

                  crossAxisSpacing: 10,
                ),

                itemBuilder:
                    (context, index) {

                  final type =
                      restaurantTypes[
                          index];

                  return SelectionCard(
                    title: type,
                    selected: provider.isRestaurantTypeSelected(type),
                    isCheckbox: true,
                    onTap: () {
                      provider.toggleRestaurantType(type);
                    },
                  );
                },
              );
            },
          ),

          const SizedBox(height: 28),

          const Text(
            'Cuisine Type *',
            style: TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 10),

          LayoutBuilder(
            builder: (context, constraints) {
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cuisines.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: constraints.maxWidth > 700 ? 3 : 2,
                  mainAxisExtent: 50,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemBuilder: (context, index) {
                  final cuisine = cuisines[index];

                  return SelectionCard(
                    title: cuisine,
                    selected: provider.isCuisineSelected(cuisine),
                    isCheckbox: true,
                    onTap: () {
                      provider.toggleCuisine(cuisine);
                    },
                  );
                },
              );
            },
          ),

          const SizedBox(height: 30),

          PrimaryButton(
            text: 'SAVE & CONTINUE',

            trailingIcon:
                Icons.arrow_forward,

            onPressed: _continue,
          ),

          const SizedBox(height: 18),

          const _PartnerRegistrationLegalFooter(),
        ],
      ),
    );
  }
}

class _PartnerRegistrationLegalFooter extends StatelessWidget {
  const _PartnerRegistrationLegalFooter();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '© 2026 DiniBee. All rights reserved.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: Color(0xFF73767C),
            ),
          ),
          SizedBox(height: 3),
          Text(
            'DiniBee is a brand of Dealit Technologies Private Limited.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: Color(0xFF73767C),
            ),
          ),
        ],
      ),
    );
  }
}

class _BusinessServiceCard extends StatelessWidget {
  const _BusinessServiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.badge,
    this.isGoldAccent = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;
  final bool isGoldAccent;

  @override
  Widget build(BuildContext context) {
    final activeColor = isGoldAccent ? const Color(0xFFFF3D00) : const Color(0xFFFF3D00);
    final bgColor = selected
        ? (isGoldAccent ? const Color(0xFFFFF3E0) : const Color(0xFFFFF3E0))
        : Colors.white;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? activeColor : const Color(0xFFE3E5EA),
              width: selected ? 1.6 : 1.0,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected ? activeColor.withValues(alpha: 0.18) : const Color(0xFFF2F4F7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: selected ? activeColor : const Color(0xFF667085),
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.black87 : const Color(0xFF1D2939),
                            ),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: activeColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badge!,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF667085),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? activeColor : Colors.transparent,
                  border: Border.all(
                    color: selected ? activeColor : const Color(0xFFD0D5DD),
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                        Icons.check,
                        size: 14,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
