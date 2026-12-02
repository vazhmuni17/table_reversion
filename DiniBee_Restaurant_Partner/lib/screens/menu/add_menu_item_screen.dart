import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/business_service.dart';
import '../../core/owner_navigation_config.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../features/settings/state/settings_provider.dart';
import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';

class AddMenuItemScreen extends StatefulWidget {
  const AddMenuItemScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<AddMenuItemScreen> createState() => _AddMenuItemScreenState();
}

class _AddMenuItemScreenState extends State<AddMenuItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _discountPriceController = TextEditingController();
  final _prepTimeController = TextEditingController(text: '15');

  String? _category;
  String _foodType = 'VEG';
  String _spiceLevel = 'MEDIUM';
  bool _available = true;
  bool _imageSelected = false;
  bool _isSaving = false;
  final Set<String> _tags = {'Veg'};
  final Set<BusinessService> _services = <BusinessService>{
    BusinessService.dineIn,
    BusinessService.takeaway,
    BusinessService.diniTicket,
  };

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _discountPriceController.dispose();
    _prepTimeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_services.isEmpty) {
      showAppMessage(context, 'Select at least one business service.');
      return;
    }

    final settings = context.read<SettingsProvider>();
    final operations = context.read<RestaurantOperationsProvider>();
    final cats = settings.menuCategories ?? [];
    if (cats.isEmpty) {
      showAppMessage(context, 'Please create a menu category first.');
      return;
    }

    final selectedCat = cats.firstWhere(
      (c) => c['name'] == _category,
      orElse: () => cats.first,
    );
    final categoryId = selectedCat['id']?.toString();
    if (categoryId == null) {
      showAppMessage(context, 'Invalid category.');
      return;
    }

    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final discount = double.tryParse(_discountPriceController.text.trim());
    final prepTime = int.tryParse(_prepTimeController.text.trim()) ?? 15;
    final version = (settings.restaurant?['version'] as num?)?.toInt() ?? 0;

    setState(() => _isSaving = true);

    final body = {
      'restaurantVersion': version,
      'categoryId': categoryId,
      'name': _nameController.text.trim(),
      'description': _descController.text.trim(),
      'basePrice': price,
      if (discount != null && discount < price) 'discountPrice': discount,
      'foodType': _foodType,
      'spiceLevel': _spiceLevel,
      'imageUrl': null,
      'available': _available,
      'preOrderAvailable': _services.contains(BusinessService.dineIn),
      'takeawayAvailable': _services.contains(BusinessService.takeaway),
      'diniTicketPreOrderAvailable': _services.contains(BusinessService.diniTicket),
      'preparationTimeMinutes': prepTime,
      'featured': false,
      'displayOrder': operations.menuItems.length,
      'variants': [],
      'addons': [],
    };

    final success = await operations.createMenuItem(body);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      showAppMessage(context, 'Menu item "${_nameController.text.trim()}" created successfully.');
      Navigator.maybePop(context);
    } else {
      showAppMessage(context, 'Failed to create menu item.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final cats = settings.menuCategories ?? [];
    if (_category == null && cats.isNotEmpty) {
      _category = cats.first['name']?.toString();
    }

    return DetailPageScaffold(
      currentModule: OwnerModule.menu,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'Add Menu Item',
                subtitle: 'Add a new item to your menu',
                showBack: true,
                actions: [
                  OutlinedButton.icon(
                    onPressed: () => showAppMessage(context, 'Preview opened.'),
                    icon: const Icon(Icons.visibility_outlined, size: 15),
                    label: const Text('Preview', style: TextStyle(fontSize: 10)),
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.ink, side: const BorderSide(color: AppColors.border), visualDensity: VisualDensity.compact),
                  ),
                ],
              ),
              const EmptySpace(16),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Basic Information', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: () => setState(() => _imageSelected = true),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 105,
                            height: 112,
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.primary, style: BorderStyle.solid)),
                            child: _imageSelected
                                ? ClipRRect(borderRadius: BorderRadius.circular(7), child: Image.asset('assets/images/tomato_soup.png', fit: BoxFit.cover))
                                : const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.cloud_upload_outlined, color: AppColors.primary, size: 24),
                                      SizedBox(height: 5),
                                      Text('Upload Image', style: TextStyle(fontSize: 9, color: AppColors.primary, fontWeight: FontWeight.w600)),
                                      Text('JPG, PNG up to 5MB', style: TextStyle(fontSize: 7, color: AppColors.muted)),
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            children: [
                              LabelField(
                                label: 'Item Name *',
                                hint: 'Enter item name',
                                controller: _nameController,
                                validator: (value) => value == null || value.trim().isEmpty ? 'Required' : null,
                              ),
                              const SizedBox(height: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Category *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                                  const SizedBox(height: 6),
                                  DropdownButtonFormField<String>(
                                    value: _category,
                                    items: cats.map((cat) {
                                      final catName = cat['name']?.toString() ?? 'Category';
                                      return DropdownMenuItem(value: catName, child: Text(catName, style: const TextStyle(fontSize: 12)));
                                    }).toList(),
                                    onChanged: (value) => setState(() => _category = value ?? _category),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LabelField(
                      label: 'Description *',
                      hint: 'Enter item description',
                      controller: _descController,
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
              const EmptySpace(10),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Service Availability',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Choose where customers can order this item.',
                      style: TextStyle(fontSize: 9, color: AppColors.body),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: BusinessService.values.map((service) {
                        final selected = _services.contains(service);
                        return FilterChip(
                          selected: selected,
                          showCheckmark: true,
                          selectedColor: AppColors.successSoft,
                          checkmarkColor: AppColors.success,
                          side: BorderSide(
                            color: selected
                                ? AppColors.success
                                : AppColors.border,
                          ),
                          label: Text(
                            service == BusinessService.dineIn
                                ? 'Dine-In'
                                : service.label,
                            style: const TextStyle(fontSize: 9.5),
                          ),
                          onSelected: (value) => setState(() {
                            value
                                ? _services.add(service)
                                : _services.remove(service);
                          }),
                        );
                      }).toList(growable: false),
                    ),
                  ],
                ),
              ),
              const EmptySpace(10),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pricing & Availability', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: LabelField(
                            label: 'Price (₹) *',
                            hint: '0.00',
                            controller: _priceController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: LabelField(
                            label: 'Discount Price (₹)',
                            hint: '0.00',
                            controller: _discountPriceController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('Availability *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Expanded(child: _AvailabilityOption(label: 'Available', subtitle: 'Item is available for order', selected: _available, onTap: () => setState(() => _available = true))),
                        const SizedBox(width: 9),
                        Expanded(child: _AvailabilityOption(label: 'Unavailable', subtitle: 'Item is currently unavailable', selected: !_available, onTap: () => setState(() => _available = false))),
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
                    const Text('Item Details', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Food Type *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                value: _foodType,
                                items: const [
                                  DropdownMenuItem(value: 'VEG', child: Text('Veg', style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(value: 'NON_VEG', child: Text('Non-Veg', style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(value: 'VEGAN', child: Text('Vegan', style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(value: 'EGG', child: Text('Egg', style: TextStyle(fontSize: 12))),
                                ],
                                onChanged: (value) => setState(() => _foodType = value ?? _foodType),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Spice Level', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                value: _spiceLevel,
                                items: const [
                                  DropdownMenuItem(value: 'NONE', child: Text('None', style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(value: 'MILD', child: Text('Mild', style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(value: 'MEDIUM', child: Text('Medium', style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(value: 'HOT', child: Text('Hot', style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(value: 'EXTRA_HOT', child: Text('Extra Hot', style: TextStyle(fontSize: 12))),
                                ],
                                onChanged: (value) => setState(() => _spiceLevel = value ?? _spiceLevel),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LabelField(
                      label: 'Preparation Time (min)',
                      controller: _prepTimeController,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 13),
                    const Text('Item Tags (Optional)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 7,
                      runSpacing: 5,
                      children: ['Spicy', 'Veg', 'Egg', 'Non-Veg', 'Vegan'].map((tag) {
                        final selected = _tags.contains(tag);
                        return FilterChip(
                          selected: selected,
                          onSelected: (value) => setState(() => value ? _tags.add(tag) : _tags.remove(tag)),
                          label: Text(tag, style: const TextStyle(fontSize: 9)),
                          avatar: Icon(tag == 'Spicy' ? Icons.local_fire_department_outlined : Icons.eco_outlined, size: 13),
                          selectedColor: AppColors.peach,
                          checkmarkColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.border),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const EmptySpace(10),
              SurfaceCard(
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Add-ons & Variants (Optional)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink)),
                          Text('Add variants like size or extras customers can choose.', style: TextStyle(fontSize: 9, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    TextButton.icon(onPressed: () => showAppMessage(context, 'Add-on row added.'), icon: const Icon(Icons.add_rounded, size: 15), label: const Text('Add Variant / Add-on', style: TextStyle(fontSize: 9))),
                  ],
                ),
              ),
              const EmptySpace(14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.maybePop(context),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46), foregroundColor: AppColors.primary, side: const BorderSide(color: AppColors.primary), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(child: PrimaryButton(label: 'Save Item', icon: Icons.save_outlined, onPressed: _save)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvailabilityOption extends StatelessWidget {
  const _AvailabilityOption({required this.label, required this.subtitle, required this.selected, required this.onTap});

  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: selected ? AppColors.primary : AppColors.border)),
        child: Row(
          children: [
            Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded, color: selected ? AppColors.primary : AppColors.body, size: 17),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  Text(subtitle, style: const TextStyle(fontSize: 7, color: AppColors.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
