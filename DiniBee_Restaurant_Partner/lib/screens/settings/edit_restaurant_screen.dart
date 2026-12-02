import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/network/api_config.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/settings/state/settings_provider.dart';
import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';

class EditRestaurantScreen extends StatefulWidget {
  const EditRestaurantScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<EditRestaurantScreen> createState() => _EditRestaurantScreenState();
}

class _EditRestaurantScreenState extends State<EditRestaurantScreen> {
  final _formKey = GlobalKey<FormState>();
  String _cuisine = 'Multi Cuisine';
  String _state = 'Tamil Nadu';

  final List<Map<String, dynamic>> _schedules = [
    {'dayOfWeek': 'MONDAY', 'openingTime': '09:00:00', 'closingTime': '23:00:00', 'closed': false},
    {'dayOfWeek': 'TUESDAY', 'openingTime': '09:00:00', 'closingTime': '23:00:00', 'closed': false},
    {'dayOfWeek': 'WEDNESDAY', 'openingTime': '09:00:00', 'closingTime': '23:00:00', 'closed': false},
    {'dayOfWeek': 'THURSDAY', 'openingTime': '09:00:00', 'closingTime': '23:00:00', 'closed': false},
    {'dayOfWeek': 'FRIDAY', 'openingTime': '09:00:00', 'closingTime': '23:00:00', 'closed': false},
    {'dayOfWeek': 'SATURDAY', 'openingTime': '09:00:00', 'closingTime': '23:00:00', 'closed': false},
    {'dayOfWeek': 'SUNDAY', 'openingTime': '09:00:00', 'closingTime': '23:00:00', 'closed': false},
  ];

  String _formatDay(String raw) {
    if (raw.isEmpty) return '';
    return raw.substring(0, 1).toUpperCase() + raw.substring(1).toLowerCase();
  }

  bool _initialized = false;
  bool _requestedInitialLoad = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final settings = context.read<SettingsProvider>();
      final session = context.read<OwnerSessionProvider>();
      if (settings.restaurant == null && session.isAuthenticated && session.hasRestaurant && !_requestedInitialLoad) {
        _requestedInitialLoad = true;
        settings.loadSettings(token: session.token!, restaurantId: session.session!.restaurantId.toString());
      }
    });
  }

  String? _imageUrl(dynamic raw) {
    final value = raw?.toString().trim() ?? '';
    if (value.isEmpty) return null;
    final parsed = Uri.tryParse(value);
    if (parsed == null) return null;
    if (parsed.hasScheme) return parsed.scheme == 'https' ? value : null;
    final api = Uri.parse(ApiConfig.baseUrl);
    final base = api.replace(path: '/', query: null, fragment: null);
    return base.resolve(value.startsWith('/') ? value.substring(1) : value).toString();
  }


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final settings = context.read<SettingsProvider>();
      final restaurant = settings.restaurant;
      if (restaurant == null) return;
      final savedCuisine = restaurant?['onboardingForm']?['cuisineType']?.toString();
      if (savedCuisine != null && ['Multi Cuisine', 'South Indian', 'North Indian', 'Continental', 'Asian'].contains(savedCuisine)) _cuisine = savedCuisine;
      final opHoursRaw = restaurant?['operatingHours'];
      List<dynamic>? schedulesList;
      if (opHoursRaw is List) {
        schedulesList = opHoursRaw;
      } else if (opHoursRaw is Map) {
        if (opHoursRaw['schedules'] is List) {
          schedulesList = opHoursRaw['schedules'] as List;
        } else if (opHoursRaw['hours'] is List) {
          schedulesList = opHoursRaw['hours'] as List;
        }
      }

      if (schedulesList != null) {
        for (final schedule in schedulesList) {
          if (schedule is Map) {
            final idx = _schedules.indexWhere((s) => s['dayOfWeek'] == schedule['dayOfWeek']);
            if (idx != -1) {
              _schedules[idx] = {
                'dayOfWeek': schedule['dayOfWeek'],
                'openingTime': schedule['openingTime'] ?? '09:00:00',
                'closingTime': schedule['closingTime'] ?? '23:00:00',
                'closed': schedule['closed'] ?? false,
              };
            }
          }
        }
      }
      _initialized = true;
    }
  }

  bool _isSaving = false;
  final Map<String, dynamic> _formData = {};

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _formKey.currentState?.save();
    
    setState(() => _isSaving = true);
    
    final session = context.read<OwnerSessionProvider>();
    final settings = context.read<SettingsProvider>();

    if (session.isAuthenticated && session.hasRestaurant) {
      final restaurant = settings.restaurant;
      
      String formatPhone(String? val, {String fallback = '+919999999999'}) {
        if (val == null) return fallback;
        final digits = val.replaceAll(RegExp(r'[^0-9]'), '');
        if (digits.isEmpty) return fallback;
        final normalized = digits.length < 8 ? digits.padRight(10, '0') : digits;
        final capped = normalized.length > 15 ? normalized.substring(0, 15) : normalized;
        return '+$capped';
      }

      String? formatOptionalPhone(String? val) {
        if (val == null) return null;
        final digits = val.replaceAll(RegExp(r'[^0-9]'), '');
        if (digits.length < 8) return null;
        final capped = digits.length > 15 ? digits.substring(0, 15) : digits;
        return '+$capped';
      }

      int curVer = restaurant?['version'] ?? 0;

      // 1. Details
      final rawType = (restaurant?['restaurantType'] ?? 'RESTAURANT').toString().toUpperCase();
      const validTypes = ['RESTAURANT', 'CAFE', 'QUICK_SERVICE', 'FINE_DINING', 'CLOUD_KITCHEN', 'FOOD_COURT'];
      final resType = validTypes.contains(rawType) ? rawType : 'RESTAURANT';

      final detailsSuccess = await settings.updateRestaurantDetails(
        token: session.token!,
        restaurantId: session.session!.restaurantId,
        body: {
          'version': curVer,
          'restaurantName': _formData['name'] ?? restaurant?['restaurantName'] ?? restaurant?['name'] ?? 'My Restaurant',
          'description': _formData['description'] ?? restaurant?['description'] ?? '',
          'restaurantType': resType,
          'email': _formData['email'] ?? restaurant?['email'] ?? 'restaurant@bookeat.com',
          'phone': formatPhone(_formData['phone'] ?? restaurant?['phone']),
          'alternatePhone': formatOptionalPhone(_formData['alternatePhone'] ?? restaurant?['alternatePhone']),
        },
      );

      if (!detailsSuccess) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        showAppMessage(context, 'Failed to save details: ${settings.error ?? "Invalid input"}');
        return;
      }

      curVer = settings.restaurant?['version'] ?? (curVer + 1);

      // 2. Location
      final zip = (_formData['zipCode'] ?? restaurant?['postalCode'] ?? restaurant?['location']?['postalCode'] ?? '600001').toString().trim();
      final locationSuccess = await settings.updateRestaurantLocation(
        token: session.token!,
        restaurantId: session.session!.restaurantId,
        body: {
          'version': curVer,
          'addressLine1': _formData['addressLine1'] ?? restaurant?['addressLine1'] ?? restaurant?['location']?['addressLine1'] ?? '123 Main Street',
          'city': _formData['city'] ?? restaurant?['city'] ?? restaurant?['location']?['city'] ?? 'Chennai',
          'state': _formData['state'] ?? _state,
          'postalCode': zip.isNotEmpty ? zip : '600001',
          'country': 'IN',
          'latitude': (restaurant?['latitude'] as num?)?.toDouble() ?? (restaurant?['location']?['latitude'] as num?)?.toDouble() ?? 13.0827,
          'longitude': (restaurant?['longitude'] as num?)?.toDouble() ?? (restaurant?['location']?['longitude'] as num?)?.toDouble() ?? 80.2707,
          'timezone': restaurant?['timezone'] ?? restaurant?['location']?['timezone'] ?? 'Asia/Kolkata',
        },
      );

      if (!locationSuccess) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        showAppMessage(context, 'Failed to save location: ${settings.error ?? "Invalid input"}');
        return;
      }

      curVer = settings.restaurant?['version'] ?? (curVer + 1);

      // 3. Operating Hours
      final hoursSuccess = await settings.updateRestaurantHours(
        token: session.token!,
        restaurantId: session.session!.restaurantId,
        body: {
          'version': curVer,
          'hours': _schedules.map((s) {
            final isClosed = s['closed'] == true;
            final open = s['openingTime']?.toString();
            final close = s['closingTime']?.toString();
            bool closesNextDay = false;
            if (!isClosed && open != null && close != null) {
              closesNextDay = close.compareTo(open) <= 0;
            }
            return {
              'dayOfWeek': s['dayOfWeek'],
              'openingTime': isClosed ? null : (open ?? '09:00:00'),
              'closingTime': isClosed ? null : (close ?? '23:00:00'),
              'closed': isClosed,
              'closesNextDay': closesNextDay,
            };
          }).toList(),
        },
      );

      if (!hoursSuccess) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        showAppMessage(context, 'Failed to save hours: ${settings.error ?? "Invalid input"}');
        return;
      }

      final extrasSuccess = await settings.updateRestaurantExtraFields(
        token: session.token!, restaurantId: session.session!.restaurantId,
        cuisine: (_formData['cuisineType'] ?? _cuisine).toString(),
        website: (_formData['website'] ?? '').toString(),
        tagline: (_formData['tagline'] ?? '').toString(),
      );
      if (!extrasSuccess) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        showAppMessage(context, 'Basic fields saved, but website/cuisine/tagline failed: ${settings.error ?? "Invalid input"}');
        return;
      }

      await settings.loadSettings(token: session.token!, restaurantId: session.session!.restaurantId);
      if (!mounted) return;
      setState(() => _isSaving = false);
      showAppMessage(context, 'Restaurant information saved successfully.');
    } else {
      if (!mounted) return;
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final restaurant = settings.restaurant;
    final businessInfo = restaurant?['businessInfo'];
    final onboardingForm = restaurant?['onboardingForm'];
    final location = restaurant?['location'];
    dynamic coverMedia = restaurant?['coverImageUrl'];
    if ((coverMedia?.toString().trim() ?? '').isEmpty && restaurant?['documents'] is List) {
      for (final doc in (restaurant!['documents'] as List).reversed) {
        if (doc is Map && doc['documentType']?.toString().toUpperCase() == 'COVER_IMAGE') {
          coverMedia = doc['fileUrl'];
          if ((coverMedia?.toString().trim() ?? '').isNotEmpty) break;
        }
      }
    }
    if (restaurant == null) {
      return DetailPageScaffold(
        currentIndex: 0,
        onRootSelected: widget.onRootSelected,
        body: PageFrame(child: Column(children: [
          const SizedBox(height: 28),
          if (settings.isLoading) const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(settings.isLoading ? 'Loading restaurant details...' : (settings.errorMessage ?? 'Restaurant information unavailable')),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () {
            final session = context.read<OwnerSessionProvider>();
            if (session.isAuthenticated && session.hasRestaurant) {
              settings.loadSettings(token: session.token!, restaurantId: session.session!.restaurantId.toString());
            }
          }, child: const Text('Retry')),
        ])),
      );
    }

    return DetailPageScaffold(
      currentIndex: 0,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'Edit Restaurant',
                subtitle: 'Update your restaurant information',
                showBack: true,
                actions: [PrimaryButton(label: _isSaving ? 'Saving...' : 'Save', expanded: false, onPressed: _isSaving ? null : _save)],
              ),
              const EmptySpace(15),
              SurfaceCard(
                child: Row(
                  children: [
                    const RestaurantLogo(radius: 35),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Restaurant Logo', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                          const Text('Recommended size: 512×512px', style: TextStyle(fontSize: 9, color: AppColors.body)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final result = await FilePicker.platform.pickFiles(
                                    type: FileType.custom,
                                    allowedExtensions: ['jpg', 'png', 'jpeg'],
                                    withData: true,
                                  );
                                  if (result != null && result.files.isNotEmpty) {
                                    final file = result.files.first;
                                    if (file.bytes != null) {
                                      if (context.mounted) {
                                        showAppMessage(context, 'Uploading logo...');
                                      }
                                      final success = await context.read<SettingsProvider>().uploadLogo(
                                        token: context.read<OwnerSessionProvider>().token!,
                                        restaurantId: context.read<OwnerSessionProvider>().session!.restaurantId,
                                        fileName: file.name,
                                        bytes: file.bytes!,
                                      );
                                      if (success && context.mounted) {
                                        showAppMessage(context, 'Logo updated successfully.');
                                      } else if (context.mounted) {
                                        showAppMessage(context, 'Failed to update logo.');
                                      }
                                    }
                                  }
                                },
                                icon: const Icon(Icons.photo_camera_outlined, size: 15),
                                label: const Text('Change Logo', style: TextStyle(fontSize: 9)),
                                style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary, side: const BorderSide(color: AppColors.primary), visualDensity: VisualDensity.compact),
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  if (context.mounted) {
                                    showAppMessage(context, 'Removing logo...');
                                  }
                                  final success = await context.read<SettingsProvider>().removeLogo(
                                    token: context.read<OwnerSessionProvider>().token!,
                                    restaurantId: context.read<OwnerSessionProvider>().session!.restaurantId,
                                  );
                                  if (success && context.mounted) {
                                    showAppMessage(context, 'Logo removed successfully.');
                                  } else if (context.mounted) {
                                    showAppMessage(context, 'Failed to remove logo.');
                                  }
                                },
                                icon: const Icon(Icons.delete_outline_rounded, size: 15),
                                label: const Text('Remove', style: TextStyle(fontSize: 9)),
                                style: OutlinedButton.styleFrom(foregroundColor: AppColors.body, side: const BorderSide(color: AppColors.border), visualDensity: VisualDensity.compact),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const EmptySpace(10),
              SurfaceCard(
                child: Row(
                  children: [
                    const Icon(Icons.landscape_outlined, size: 34, color: AppColors.primary),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Restaurant Cover Image', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                          const Text('Used as the restaurant background/banner image', style: TextStyle(fontSize: 9, color: AppColors.body)),
                          if (_imageUrl(coverMedia) != null) ...[
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                _imageUrl(coverMedia)!,
                                height: 100, width: double.infinity, fit: BoxFit.cover,
                                headers: context.read<OwnerSessionProvider>().token == null
                                    ? null
                                    : {'Authorization': 'Bearer ${context.read<OwnerSessionProvider>().token!}'},
                                errorBuilder: (_, __, ___) => const SizedBox(
                                  height: 60, child: Center(child: Text('Cover image unavailable')),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['jpg', 'png', 'jpeg'], withData: true);
                                  if (result == null || result.files.isEmpty || result.files.first.bytes == null) return;
                                  final file = result.files.first;
                                  final success = await context.read<SettingsProvider>().uploadCoverImage(
                                    token: context.read<OwnerSessionProvider>().token!,
                                    restaurantId: context.read<OwnerSessionProvider>().session!.restaurantId,
                                    fileName: file.name,
                                    bytes: file.bytes!,
                                  );
                                  if (!context.mounted) return;
                                  showAppMessage(context, success ? 'Cover image updated successfully.' : 'Failed to update cover image: ${context.read<SettingsProvider>().error ?? "Backend rejected the upload"}');
                                },
                                icon: const Icon(Icons.image_outlined, size: 15),
                                label: const Text('Change Cover', style: TextStyle(fontSize: 9)),
                                style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary, side: const BorderSide(color: AppColors.primary), visualDensity: VisualDensity.compact),
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final success = await context.read<SettingsProvider>().removeCoverImage(
                                    token: context.read<OwnerSessionProvider>().token!,
                                    restaurantId: context.read<OwnerSessionProvider>().session!.restaurantId,
                                  );
                                  if (!context.mounted) return;
                                  showAppMessage(context, success ? 'Cover image removed successfully.' : 'Failed to remove cover image: ${context.read<SettingsProvider>().error ?? "Backend rejected the request"}');
                                },
                                icon: const Icon(Icons.delete_outline_rounded, size: 15),
                                label: const Text('Remove', style: TextStyle(fontSize: 9)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const EmptySpace(10),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Basic Information', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: LabelField(label: 'Restaurant Name', initialValue: restaurant?['restaurantName'] ?? restaurant?['name'] ?? '', validator: (value) => value == null || value.trim().isEmpty ? 'Required' : null, onSaved: (value) => _formData['name'] = value)),
                        const SizedBox(width: 10),
                        Expanded(child: LabelField(label: 'Restaurant ID', initialValue: (restaurant?['id']?.toString() ?? '').length >= 8 ? (restaurant?['id']?.toString() ?? '').substring(0, 8) : (restaurant?['id']?.toString() ?? ''), readOnly: true)),
                      ],
                    ),
                    const SizedBox(height: 11),
                    const Text('Cuisine Type', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _cuisine,
                      iconSize: 18,
                      items: const ['Multi Cuisine', 'South Indian', 'North Indian', 'Continental', 'Asian'].map((value) => DropdownMenuItem(value: value, child: Text(value, style: const TextStyle(fontSize: 12)))).toList(),
                      onChanged: (value) => setState(() => _cuisine = value ?? _cuisine),
                      onSaved: (value) => _formData['cuisineType'] = value,
                    ),
                    const SizedBox(height: 11),
                    LabelField(label: 'Tagline', initialValue: onboardingForm?['tagline'] ?? businessInfo?['tagline'] ?? '', onSaved: (value) => _formData['tagline'] = value),
                  ],
                ),
              ),
              const EmptySpace(10),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Contact Information', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: LabelField(label: 'Phone Number', initialValue: restaurant?['phone'] ?? businessInfo?['phone'] ?? '', keyboardType: TextInputType.phone, onSaved: (value) => _formData['phone'] = value)),
                        const SizedBox(width: 10),
                        Expanded(child: LabelField(label: 'Alternate Number', initialValue: restaurant?['alternatePhone'] ?? businessInfo?['alternatePhone'] ?? '', keyboardType: TextInputType.phone, onSaved: (value) => _formData['alternatePhone'] = value)),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        Expanded(child: LabelField(label: 'Email Address', initialValue: restaurant?['email'] ?? businessInfo?['email'] ?? '', keyboardType: TextInputType.emailAddress, onSaved: (value) => _formData['email'] = value)),
                        const SizedBox(width: 10),
                        Expanded(child: LabelField(label: 'Website', initialValue: onboardingForm?['website'] ?? businessInfo?['website'] ?? '', keyboardType: TextInputType.url, onSaved: (value) => _formData['website'] = value)),
                      ],
                    ),
                  ],
                ),
              ),
              const EmptySpace(10),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Address', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 12),
                    LabelField(
                      label: 'Address',
                      initialValue: restaurant?['addressLine1'] ?? location?['addressLine1'] ?? '',
                      maxLines: 2,
                      onSaved: (value) => _formData['addressLine1'] = value,
                      suffixIcon: TextButton.icon(onPressed: () => showAppMessage(context, 'Map location selector opened.'), icon: const Icon(Icons.location_on_rounded, size: 16), label: const Text('Locate on Map', style: TextStyle(fontSize: 9))),
                    ),
                    const SizedBox(height: 11),
                    LabelField(label: 'City', initialValue: restaurant?['city'] ?? location?['city'] ?? '', onSaved: (value) => _formData['city'] = value),
                    const SizedBox(height: 11),
                    const Text('State', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _state,
                      items: const ['Tamil Nadu', 'Karnataka', 'Kerala', 'Andhra Pradesh']
                          .map((value) => DropdownMenuItem(value: value, child: Text(value, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)))).toList(),
                      onChanged: (value) => setState(() => _state = value ?? _state),
                      onSaved: (value) => _formData['state'] = value,
                    ),
                    const SizedBox(height: 11),
                    LabelField(label: 'Pincode', initialValue: restaurant?['postalCode'] ?? location?['postalCode'] ?? location?['zipCode'] ?? '', keyboardType: TextInputType.number, onSaved: (value) => _formData['zipCode'] = value),
                  ],
                ),
              ),
              const EmptySpace(10),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Business Hours', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 10),
                    ..._schedules.asMap().entries.map(
                      (entry) {
                        final schedule = entry.value;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: _BusinessHoursRow(
                            day: _formatDay(schedule['dayOfWeek'].toString()),
                            start: schedule['openingTime'],
                            end: schedule['closingTime'],
                            enabled: !schedule['closed'],
                            onChanged: (value) => setState(() => schedule['closed'] = !value),
                            onStartChanged: (value) => setState(() => schedule['openingTime'] = value),
                            onEndChanged: (value) => setState(() => schedule['closingTime'] = value),
                          ),
                        );
                      }
                    ),
                    const SizedBox(height: 5),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => showAppMessage(context, 'Special hours row added.'),
                        icon: const Icon(Icons.add_rounded, size: 15),
                        label: const Text('Add Special Hours', style: TextStyle(fontSize: 10)),
                        style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary, side: const BorderSide(color: AppColors.border)),
                      ),
                    ),
                  ],
                ),
              ),
              const EmptySpace(10),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Description', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 10),
                    LabelField(
                      label: 'Restaurant Description',
                      initialValue: restaurant?['description'] ?? 'Spice Garden Restaurant offers a perfect blend of delicious food, warm ambiance and excellent service.',
                      maxLines: 3,
                      onSaved: (value) => _formData['description'] = value,
                    ),
                  ],
                ),
              ),
              const EmptySpace(14),
              PrimaryButton(label: 'Save Restaurant', icon: Icons.save_outlined, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}

class _BusinessHoursRow extends StatelessWidget {
  const _BusinessHoursRow({
    required this.day,
    required this.start,
    required this.end,
    required this.enabled,
    required this.onChanged,
    required this.onStartChanged,
    required this.onEndChanged,
  });

  final String day;
  final String start;
  final String end;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final ValueChanged<String?> onStartChanged;
  final ValueChanged<String?> onEndChanged;

  List<String> _generateTimes() {
    final times = <String>[];
    for (int h = 0; h < 24; h++) {
      final hour = h.toString().padLeft(2, '0');
      times.add('$hour:00:00');
      times.add('$hour:30:00');
    }
    return times;
  }

  String _formatTime(String timeStr) {
    if (timeStr.isEmpty) return timeStr;
    try {
      final parts = timeStr.split(':');
      final h = int.parse(parts[0]);
      final m = parts[1];
      final ampm = h >= 12 ? 'PM' : 'AM';
      var hour = h > 12 ? h - 12 : h;
      if (hour == 0) hour = 12;
      return '${hour.toString().padLeft(2, '0')}:$m $ampm';
    } catch (_) {
      return timeStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final times = _generateTimes();
    
    if (!times.contains(start)) times.insert(0, start);
    if (!times.contains(end)) times.insert(0, end);
    times.sort();

    return Row(
      children: [
        SizedBox(width: 36, child: Text(day.length > 3 ? day.substring(0, 3) : day, style: const TextStyle(fontSize: 10, color: AppColors.ink))),
        Expanded(
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: start,
            iconSize: 16,
            items: times.map((value) => DropdownMenuItem(value: value, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(_formatTime(value), maxLines: 1, style: const TextStyle(fontSize: 10))))).toList(),
            onChanged: enabled ? onStartChanged : null,
            decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8)),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: end,
            iconSize: 16,
            items: times.map((value) => DropdownMenuItem(value: value, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(_formatTime(value), maxLines: 1, style: const TextStyle(fontSize: 10))))).toList(),
            onChanged: enabled ? onEndChanged : null,
            decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8)),
          ),
        ),
        const SizedBox(width: 2),
        SizedBox(width: 43, child: FittedBox(fit: BoxFit.scaleDown, child: Switch.adaptive(value: enabled, activeTrackColor: AppColors.primary, onChanged: onChanged))),
      ],
    );
  }
}
