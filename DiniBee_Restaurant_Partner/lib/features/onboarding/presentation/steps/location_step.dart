import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';

import '../../provider/onboarding_provider.dart';

class LocationStep
    extends StatefulWidget {

  const LocationStep({
    super.key,
  });

  @override
  State<LocationStep>
      createState() =>
          _LocationStepState();
}

class _LocationStepState
    extends State<LocationStep> {

  final formKey = GlobalKey<FormState>();

  final address1 =
      TextEditingController();

  final address2 =
      TextEditingController();

  final city =
      TextEditingController();

  final state =
      TextEditingController();

  final country =
      TextEditingController(
    text: 'India',
  );

  final postalCode =
      TextEditingController();

  final landmark =
      TextEditingController();

  final latitude = TextEditingController();
  final longitude = TextEditingController();
  final timezone = TextEditingController();

  @override
  void initState() {
    super.initState();
    final d = context.read<OnboardingProvider>().data;
    address1.text = d.addressLine1; address2.text = d.addressLine2;
    city.text = d.city; state.text = d.state;
    // Display the full country name in the onboarding UI while keeping the
    // existing API contract. RestaurantOnboardingModel.toLocationRequest()
    // normalizes INDIA back to the ISO code IN before sending it to backend.
    final storedCountry = d.country.trim();
    country.text = storedCountry.isEmpty || storedCountry.toUpperCase() == 'IN'
        ? 'INDIA'
        : storedCountry.toUpperCase();
    postalCode.text = d.postalCode; landmark.text = d.landmark;
    latitude.text = d.latitude?.toString() ?? ''; longitude.text = d.longitude?.toString() ?? '';
    timezone.text = d.timezone;
  }

  @override
  void dispose() {
    for (final c in [address1,address2,city,state,country,postalCode,landmark,latitude,longitude,timezone]) { c.dispose(); }
    super.dispose();
  }

  String? coordinate(String? value, double limit) {
    final n = double.tryParse(value?.trim() ?? '');
    return n == null || !n.isFinite || n.abs() > limit ? 'Enter a value between -$limit and $limit' : null;
  }

  void _continue() {
    if (!(formKey.currentState?.validate() ?? false)) return;

    final provider =
        context.read<
            OnboardingProvider>();

    provider.data.addressLine1 =
        address1.text.trim();

    provider.data.addressLine2 =
        address2.text.trim();

    provider.data.city =
        city.text.trim();

    provider.data.state =
        state.text.trim();

    provider.data.country =
        country.text.trim();

    provider.data.postalCode =
        postalCode.text.trim();

    provider.data.landmark =
        landmark.text.trim();

    provider.data.latitude = double.parse(latitude.text.trim());
    provider.data.longitude = double.parse(longitude.text.trim());
    provider.data.timezone = timezone.text.trim();
    provider.nextStep();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        const Text(
          'Step 2 of 12',

          style: TextStyle(
            color:
                Color(0xFFFF3D00),

            fontWeight:
                FontWeight.bold,
          ),
        ),

        const SizedBox(height: 7),

        const Text(
          'Where is your restaurant located?',

          style: TextStyle(
            fontSize: 24,
            fontWeight:
                FontWeight.bold,
          ),
        ),

        const SizedBox(height: 25),

        AppTextField(
          label: 'Address Line 1',
          hint:
              'Enter restaurant address',
          controller: address1,
          required: true,
          prefixIcon:
              Icons.location_on_outlined,
          validator: (value) =>
              value == null || value.trim().isEmpty ? 'Address Line 1 is required' : null,
        ),

        const SizedBox(height: 16),

        AppTextField(
          label: 'Address Line 2',
          hint:
              'Apartment, floor, etc. (optional)',
          controller: address2,
        ),

        const SizedBox(height: 16),

        LayoutBuilder(
          builder:
              (context, constraints) {

            final desktop =
                constraints.maxWidth >
                    700;

            final width = desktop
                ? (constraints.maxWidth -
                        16) /
                    2
                : constraints.maxWidth;

            return Wrap(
              spacing: 16,
              runSpacing: 16,

              children: [
                SizedBox(
                  width: width,

                  child: AppTextField(
                    label: 'City',
                    hint: 'Enter city',
                    controller: city,
                    required: true,
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'City is required' : null,
                  ),
                ),

                SizedBox(
                  width: width,

                  child: AppTextField(
                    label: 'State',
                    hint: 'Enter state',
                    controller: state,
                    required: true,
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'State is required' : null,
                  ),
                ),

                SizedBox(
                  width: width,

                  child: AppTextField(
                    label: 'Country',
                    hint: 'Country',
                    controller: country,
                    required: true,
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'Country is required' : null,
                  ),
                ),

                SizedBox(
                  width: width,

                  child: AppTextField(
                    label:
                        'ZIP / Postal Code',
                    hint:
                        'Enter postal code',
                    controller:
                        postalCode,
                    required: true,
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'Postal code is required' : null,
                  ),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 16),

        AppTextField(
          label: 'Landmark',
          hint:
              'Enter nearby landmark',
          controller: landmark,
        ),

/*
        const SizedBox(height: 20),

        Container(
          height: 230,
          width: double.infinity,

          decoration: BoxDecoration(
            color:
                const Color(
                  0xFFFFF8E6,
                ),

            borderRadius:
                BorderRadius.circular(15),

            border: Border.all(
              color:
                  const Color(
                    0xFFFF3D00,
                  ),
            ),
          ),

          child: const Center(
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,

              children: [
                Icon(
                  Icons
                      .map_outlined,
                  size: 50,
                  color:
                      Color(
                        0xFFFF3D00,
                      ),
                ),

                SizedBox(height: 10),

                Text(
                  'Pin your restaurant location',
                  style: TextStyle(
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),

                Text(
                  'Google Maps integration will be added here',
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ), */

        const SizedBox(height: 16),
        AppTextField(label: 'Latitude', hint: 'Restaurant map latitude', controller: latitude,
          required: true, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          validator: (v) => coordinate(v, 90)),
        const SizedBox(height: 16),
        AppTextField(label: 'Longitude', hint: 'Restaurant map longitude', controller: longitude,
          required: true, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          validator: (v) => coordinate(v, 180)),
        const SizedBox(height: 16),
        AppTextField(label: 'Time zone', hint: 'Asia/Kolkata', controller: timezone, required: true,
          validator: (v) => v == null || v.trim().isEmpty ? 'Enter a time zone' : null),
        const SizedBox(height: 20),
        PrimaryButton(
          text: 'SAVE & CONTINUE',
          trailingIcon: Icons.arrow_forward,
          onPressed: _continue,
        ),
      ],
    ),
    );
  }
}