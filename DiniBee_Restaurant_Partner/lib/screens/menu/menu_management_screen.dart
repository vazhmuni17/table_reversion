import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/business_service.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/settings/state/settings_provider.dart';
import '../../models/app_models.dart';
import '../../widgets/ui_components.dart';

class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({
    required this.onAddItem,
    required this.onOpenCategories,
    super.key,
  });

  final VoidCallback onAddItem;
  final VoidCallback onOpenCategories;

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuHeaderIconButton extends StatelessWidget {
  const _MenuHeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, size: 19),
    );
  }
}

class _MenuManagementScreenState extends State<MenuManagementScreen> {
  int _viewMode = 0; // 0 = Items, 1 = Categories
  int _selectedCategory = 0;
  bool _gridView = false;
  bool _showSearch = false;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final session = context.read<OwnerSessionProvider>();
      if (!session.isAuthenticated || !session.hasRestaurant || session.token == null) return;
      final restaurantId = session.session!.restaurantId.toString();
      await context.read<SettingsProvider>().loadSettings(
            token: session.token!,
            restaurantId: restaurantId,
          );
      if (!mounted) return;
      final operations = context.read<RestaurantOperationsProvider>();
      operations.updateContext(session.token!, restaurantId);
      await operations.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _buildCategoryTabs(List<dynamic>? serverCategories) {
    final list = <String>['All Items'];
    if (serverCategories != null) {
      for (final cat in serverCategories) {
        final name = cat['name']?.toString();
        if (name != null && name.isNotEmpty && !list.contains(name)) {
          list.add(name);
        }
      }
    }
    return list;
  }

  List<MenuItemModel> _filteredItems(
    List<MenuItemModel> items,
    List<String> categoryTabs,
  ) {
    var result = items;
    if (_selectedCategory > 0 && _selectedCategory < categoryTabs.length) {
      final category = categoryTabs[_selectedCategory];
      result = result.where((item) => item.category == category).toList();
    }
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result
          .where((item) =>
              item.name.toLowerCase().contains(q) ||
              item.description.toLowerCase().contains(q) ||
              item.category.toLowerCase().contains(q))
          .toList();
    }
    return result;
  }

  void _toggle(MenuItemModel item, bool enabled) {
    context.read<RestaurantOperationsProvider>().updateMenuItem(
          item,
          item.copyWith(
            availability: enabled
                ? MenuAvailability.available
                : MenuAvailability.unavailable,
          ),
        );
  }

  void _toggleService(
    MenuItemModel item,
    BusinessService service,
    bool enabled,
  ) {
    final services = <BusinessService>{...item.services};
    enabled ? services.add(service) : services.remove(service);
    context.read<RestaurantOperationsProvider>().updateMenuItem(
          item,
          item.copyWith(services: services),
        );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RestaurantOperationsProvider>();
    final settings = context.watch<SettingsProvider>();

    if (!provider.started) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.read<RestaurantOperationsProvider>().ensureLoaded();
        }
      });
    }

    final categoryTabs = _buildCategoryTabs(settings.menuCategories);
    if (_selectedCategory >= categoryTabs.length) {
      _selectedCategory = 0;
    }
    final filtered = _filteredItems(provider.menuItems, categoryTabs);

    return PageFrame(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // v50: compact responsive menu header. Keep the title on one line
          // on phone widths and remove the old "CRUD Operations" subtitle.
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  _viewMode == 0 ? 'Menu Management' : 'Menu Categories',
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              _MenuHeaderIconButton(
                tooltip: 'Refresh menu',
                icon: Icons.refresh_rounded,
                onPressed: () =>
                    context.read<RestaurantOperationsProvider>().load(),
              ),
              PopupMenuButton<int>(
                tooltip: 'Filter menu',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 34,
                  height: 34,
                ),
                icon: const Icon(Icons.tune_rounded, size: 19),
                initialValue: _selectedCategory,
                onSelected: (value) =>
                    setState(() => _selectedCategory = value),
                itemBuilder: (_) => List.generate(
                  categoryTabs.length,
                  (index) => PopupMenuItem<int>(
                    value: index,
                    child: Text(categoryTabs[index]),
                  ),
                ),
              ),
              _MenuHeaderIconButton(
                tooltip: _showSearch ? 'Close search' : 'Search menu',
                icon: _showSearch
                    ? Icons.close_rounded
                    : Icons.search_rounded,
                onPressed: () {
                  setState(() {
                    _showSearch = !_showSearch;
                    if (!_showSearch) {
                      _searchController.clear();
                      _searchQuery = '';
                    }
                  });
                },
              ),
              const SizedBox(width: 4),
              SizedBox(
                height: 36,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _viewMode == 0
                      ? () => _showAddItemDialog(
                            context,
                            settings.menuCategories ?? [],
                          )
                      : () => _showAddCategoryDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: Text(
                    _viewMode == 0 ? 'Add Item' : 'Add',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Full Menu & Category',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const EmptySpace(10),

          // Main View Mode Selector (Items vs Categories)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.peachSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _viewMode = 0),
                    borderRadius: BorderRadius.circular(7),
                    child: Container(
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _viewMode == 0 ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                        boxShadow: _viewMode == 0
                            ? const [
                                BoxShadow(
                                  color: Color(0x14000000),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.restaurant_menu_rounded,
                            size: 16,
                            color: _viewMode == 0 ? AppColors.primary : AppColors.body,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Menu Items (${provider.menuItems.length})',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: _viewMode == 0 ? FontWeight.w700 : FontWeight.w500,
                              color: _viewMode == 0 ? AppColors.primary : AppColors.body,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _viewMode = 1),
                    borderRadius: BorderRadius.circular(7),
                    child: Container(
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _viewMode == 1 ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                        boxShadow: _viewMode == 1
                            ? const [
                                BoxShadow(
                                  color: Color(0x14000000),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.category_outlined,
                            size: 16,
                            color: _viewMode == 1 ? AppColors.primary : AppColors.body,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Categories (${settings.menuCategories?.length ?? 0})',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: _viewMode == 1 ? FontWeight.w700 : FontWeight.w500,
                              color: _viewMode == 1 ? AppColors.primary : AppColors.body,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const EmptySpace(12),

          if (_showSearch) ...[
            TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: _viewMode == 0 ? 'Search items by name, category, or description...' : 'Search categories...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
            ),
            const EmptySpace(12),
          ],

          if (_viewMode == 0) ...[
            // Category scroll tabs
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categoryTabs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final selected = index == _selectedCategory;
                  return InkWell(
                    onTap: () => setState(() => _selectedCategory = index),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.peach : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Text(
                        categoryTabs[index],
                        style: TextStyle(
                          fontSize: 11,
                          color: selected ? AppColors.primary : AppColors.ink,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const EmptySpace(12),
            _MenuMetricGrid(
              total: provider.menuItems.length,
              available: provider.menuItems
                  .where((item) => item.availability == MenuAvailability.available)
                  .length,
              unavailable: provider.menuItems
                  .where((item) => item.availability == MenuAvailability.unavailable)
                  .length,
              outOfStock: provider.menuItems
                  .where((item) => item.availability == MenuAvailability.outOfStock)
                  .length,
              onOpenCategories: () => setState(() => _viewMode = 1),
            ),
            const EmptySpace(12),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Text(
                    'Showing ${filtered.length} of ${provider.menuItems.length} items',
                    style: const TextStyle(fontSize: 10, color: AppColors.body, fontWeight: FontWeight.w500),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'List view',
                    onPressed: () => setState(() => _gridView = false),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.format_list_bulleted_rounded,
                      size: 20,
                      color: !_gridView ? AppColors.primary : AppColors.body,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Grid view',
                    onPressed: () => setState(() => _gridView = true),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.grid_view_outlined,
                      size: 18,
                      color: _gridView ? AppColors.primary : AppColors.body,
                    ),
                  ),
                ],
              ),
            ),
            const EmptySpace(11),
            if (filtered.isEmpty)
              SurfaceCard(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        const Icon(Icons.lunch_dining_outlined, size: 40, color: AppColors.muted),
                        const SizedBox(height: 10),
                        const Text(
                          'No menu items found.',
                          style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Click "+ Add Item" to add your first menu item.',
                          style: TextStyle(fontSize: 10, color: AppColors.body),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => _showAddItemDialog(context, settings.menuCategories ?? []),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Add Item'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (_gridView)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.82,
                ),
                itemBuilder: (context, index) => _MenuGridCard(
                  item: filtered[index],
                  onToggle: (value) => _toggle(filtered[index], value),
                  onServiceToggle: (service, value) =>
                      _toggleService(filtered[index], service, value),
                  onEdit: () => _showEditItemDialog(context, filtered[index], settings.menuCategories ?? []),
                  onDelete: () => _showDeleteItemDialog(context, filtered[index]),
                ),
              )
            else
              Column(
                children: filtered
                    .map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: _MenuListCard(
                            item: item,
                            onToggle: (value) => _toggle(item, value),
                            onServiceToggle: (service, value) =>
                                _toggleService(item, service, value),
                            onEdit: () => _showEditItemDialog(context, item, settings.menuCategories ?? []),
                            onDelete: () => _showDeleteItemDialog(context, item),
                          ),
                        ))
                    .toList(),
              ),
          ] else ...[
            // Categories View
            _CategoriesTabView(
              categories: settings.menuCategories ?? [],
              menuItems: provider.menuItems,
              onAddCategory: () => _showAddCategoryDialog(context),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showAddItemDialog(BuildContext context, List<dynamic> categories) async {
    if (categories.isEmpty) {
      showAppMessage(context, 'Please create a menu category first.');
      setState(() => _viewMode = 1);
      return;
    }

    final nameController = TextEditingController();
    final descController = TextEditingController();
    final priceController = TextEditingController();
    final discountController = TextEditingController();
    final imageUrlController = TextEditingController();
    Uint8List? pickedImageBytes;
    String? pickedImageName;
    String? selectedPresetAsset;
    String? selectedPresetUrl;
    String selectedCatId = categories.first['id'].toString();
    String selectedFoodType = 'VEG';
    String selectedSpiceLevel = 'MEDIUM';
    bool isAvailable = true;
    bool isUploadingImage = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Menu Item'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Photo Selection Area
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () async {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
                            withData: true,
                          );
                          if (result != null && result.files.isNotEmpty) {
                            final file = result.files.single;
                            if (file.bytes != null) {
                              setDialogState(() {
                                pickedImageBytes = file.bytes;
                                pickedImageName = file.name;
                                selectedPresetAsset = null;
                                selectedPresetUrl = null;
                              });
                            }
                          }
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.5), width: 1.5),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: _buildDialogImagePreview(
                              pickedBytes: pickedImageBytes,
                              presetAsset: selectedPresetAsset,
                              presetUrl: selectedPresetUrl,
                              urlText: imageUrlController.text.trim(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Item Photo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            const SizedBox(height: 3),
                            const Text('Add appetizing food photo for customers', style: TextStyle(fontSize: 9, color: AppColors.body)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    visualDensity: VisualDensity.compact,
                                    textStyle: const TextStyle(fontSize: 10),
                                  ),
                                  onPressed: () async {
                                    final result = await FilePicker.platform.pickFiles(
                                      type: FileType.custom,
                                      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
                                      withData: true,
                                    );
                                    if (result != null && result.files.isNotEmpty) {
                                      final file = result.files.single;
                                      if (file.bytes != null) {
                                        setDialogState(() {
                                          pickedImageBytes = file.bytes;
                                          pickedImageName = file.name;
                                          selectedPresetAsset = null;
                                          selectedPresetUrl = null;
                                        });
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.upload_file_rounded, size: 14),
                                  label: const Text('Upload'),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    visualDensity: VisualDensity.compact,
                                    textStyle: const TextStyle(fontSize: 10),
                                  ),
                                  onPressed: () => _openFoodPresetPicker(context, (preset) {
                                    setDialogState(() {
                                      selectedPresetAsset = preset.asset;
                                      selectedPresetUrl = preset.cdnUrl;
                                      pickedImageBytes = null;
                                      pickedImageName = null;
                                      imageUrlController.text = preset.cdnUrl;
                                      if (nameController.text.trim().isEmpty) {
                                        nameController.text = preset.label;
                                      }
                                    });
                                  }),
                                  icon: const Icon(Icons.fastfood_outlined, size: 14),
                                  label: const Text('Presets'),
                                ),
                                if (pickedImageBytes != null || selectedPresetAsset != null || imageUrlController.text.isNotEmpty)
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                      visualDensity: VisualDensity.compact,
                                      foregroundColor: Colors.red,
                                      textStyle: const TextStyle(fontSize: 10),
                                    ),
                                    onPressed: () {
                                      setDialogState(() {
                                        pickedImageBytes = null;
                                        pickedImageName = null;
                                        selectedPresetAsset = null;
                                        selectedPresetUrl = null;
                                        imageUrlController.clear();
                                      });
                                    },
                                    child: const Text('Remove'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: imageUrlController,
                    decoration: InputDecoration(
                      labelText: 'Image URL (optional)',
                      hintText: 'https://images.example.com/item.jpg',
                      isDense: true,
                      prefixIcon: const Icon(Icons.link_rounded, size: 16),
                      suffixIcon: imageUrlController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 14),
                              onPressed: () => setDialogState(() => imageUrlController.clear()),
                            )
                          : null,
                    ),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Item Name *', hintText: 'e.g. Butter Chicken'),
                  ),
                  const SizedBox(height: 12),
                  const Text('Category *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: selectedCatId,
                    items: categories.map((c) {
                      return DropdownMenuItem(
                        value: c['id'].toString(),
                        child: Text(c['name']?.toString() ?? 'Category', style: const TextStyle(fontSize: 12)),
                      );
                    }).toList(),
                    onChanged: (val) => setDialogState(() => selectedCatId = val ?? selectedCatId),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: priceController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Base Price (₹) *', hintText: '0.00'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: discountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Discount Price (₹)', hintText: '0.00'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Food Type', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              value: selectedFoodType,
                              items: const [
                                DropdownMenuItem(value: 'VEG', child: Text('Veg', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'NON_VEG', child: Text('Non-Veg', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'VEGAN', child: Text('Vegan', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'EGG', child: Text('Egg', style: TextStyle(fontSize: 12))),
                              ],
                              onChanged: (val) => setDialogState(() => selectedFoodType = val ?? selectedFoodType),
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
                              value: selectedSpiceLevel,
                              items: const [
                                DropdownMenuItem(value: 'NONE', child: Text('None', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'MILD', child: Text('Mild', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'MEDIUM', child: Text('Medium', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'HOT', child: Text('Hot', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'EXTRA_HOT', child: Text('Extra Hot', style: TextStyle(fontSize: 12))),
                              ],
                              onChanged: (val) => setDialogState(() => selectedSpiceLevel = val ?? selectedSpiceLevel),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description', hintText: 'Item description'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Available for order'),
                      Switch.adaptive(
                        value: isAvailable,
                        activeColor: AppColors.success,
                        onChanged: (val) => setDialogState(() => isAvailable = val),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isUploadingImage
                  ? null
                  : () async {
                      final name = nameController.text.trim();
                      final price = double.tryParse(priceController.text.trim());
                      if (name.isEmpty || price == null || price <= 0) {
                        showAppMessage(context, 'Please enter a valid item name and price.');
                        return;
                      }
                      final discount = double.tryParse(discountController.text.trim());
                      final settings = context.read<SettingsProvider>();
                      final operations = context.read<RestaurantOperationsProvider>();
                      final version = (settings.restaurant?['version'] as num?)?.toInt() ?? 0;

                      setDialogState(() => isUploadingImage = true);

                      String? finalImageUrl = imageUrlController.text.trim().isNotEmpty
                          ? imageUrlController.text.trim()
                          : selectedPresetUrl;

                      if (pickedImageBytes != null && pickedImageName != null) {
                        final uploadedUrl = await operations.uploadMenuImage(
                          pickedImageBytes!,
                          pickedImageName!,
                        );
                        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
                          finalImageUrl = uploadedUrl;
                        }
                      }

                      if (finalImageUrl != null && finalImageUrl.isEmpty) {
                        finalImageUrl = null;
                      }
                      if (finalImageUrl != null &&
                          !finalImageUrl.startsWith('http://') &&
                          !finalImageUrl.startsWith('https://')) {
                        finalImageUrl = null;
                      }

                      final body = {
                        'restaurantVersion': version,
                        'categoryId': selectedCatId,
                        'name': name,
                        'description': descController.text.trim(),
                        'basePrice': price,
                        if (discount != null && discount < price) 'discountPrice': discount,
                        'foodType': selectedFoodType,
                        'spiceLevel': selectedSpiceLevel,
                        'imageUrl': finalImageUrl,
                        'available': isAvailable,
                        'preOrderAvailable': true,
                        'takeawayAvailable': true,
                        'diniTicketPreOrderAvailable': true,
                        'preparationTimeMinutes': 15,
                        'featured': false,
                        'displayOrder': operations.menuItems.length,
                        'variants': [],
                        'addons': [],
                      };

                      final success = await operations.createMenuItem(body);
                      if (mounted) {
                        if (success) {
                          showAppMessage(context, 'Menu item "$name" added successfully.');
                        } else {
                          showAppMessage(context, 'Failed to add menu item.');
                        }
                      }
                      if (mounted) Navigator.pop(dialogContext);
                    },
              child: isUploadingImage
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Add Item'),
            ),
          ],
        ),
      ),
    );
    // Controllers are scoped to the dialog route. Do not dispose them here:
    // showDialog completes while the web route can still be running its reverse
    // animation, and TextField may briefly rebuild with the same controller.
  }

  Future<void> _showEditItemDialog(
    BuildContext context,
    MenuItemModel item,
    List<dynamic> categories,
  ) async {
    final nameController = TextEditingController(text: item.name);
    final descController = TextEditingController(text: item.description);
    final priceController = TextEditingController(text: item.price.toString());
    final discountController = TextEditingController(
      text: item.discountPrice != null ? item.discountPrice.toString() : '',
    );
    final imageUrlController = TextEditingController(text: item.imageUrl ?? '');
    Uint8List? pickedImageBytes;
    String? pickedImageName;
    String? selectedPresetAsset;
    String? selectedPresetUrl;
    String selectedCatId = item.categoryId ?? (categories.isNotEmpty ? categories.first['id'].toString() : '');
    String selectedFoodType = item.foodType;
    String selectedSpiceLevel = item.spiceLevel;
    bool isAvailable = item.availability == MenuAvailability.available;
    bool isUploadingImage = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Menu Item'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Photo Selection Area
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () async {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
                            withData: true,
                          );
                          if (result != null && result.files.isNotEmpty) {
                            final file = result.files.single;
                            if (file.bytes != null) {
                              setDialogState(() {
                                pickedImageBytes = file.bytes;
                                pickedImageName = file.name;
                                selectedPresetAsset = null;
                                selectedPresetUrl = null;
                              });
                            }
                          }
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.5), width: 1.5),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: _buildDialogImagePreview(
                              pickedBytes: pickedImageBytes,
                              presetAsset: selectedPresetAsset,
                              presetUrl: selectedPresetUrl,
                              urlText: imageUrlController.text.trim(),
                              fallbackAsset: item.asset,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Item Photo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            const SizedBox(height: 3),
                            const Text('Change or update item photo', style: TextStyle(fontSize: 9, color: AppColors.body)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    visualDensity: VisualDensity.compact,
                                    textStyle: const TextStyle(fontSize: 10),
                                  ),
                                  onPressed: () async {
                                    final result = await FilePicker.platform.pickFiles(
                                      type: FileType.custom,
                                      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
                                      withData: true,
                                    );
                                    if (result != null && result.files.isNotEmpty) {
                                      final file = result.files.single;
                                      if (file.bytes != null) {
                                        setDialogState(() {
                                          pickedImageBytes = file.bytes;
                                          pickedImageName = file.name;
                                          selectedPresetAsset = null;
                                          selectedPresetUrl = null;
                                        });
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.upload_file_rounded, size: 14),
                                  label: const Text('Upload'),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    visualDensity: VisualDensity.compact,
                                    textStyle: const TextStyle(fontSize: 10),
                                  ),
                                  onPressed: () => _openFoodPresetPicker(context, (preset) {
                                    setDialogState(() {
                                      selectedPresetAsset = preset.asset;
                                      selectedPresetUrl = preset.cdnUrl;
                                      pickedImageBytes = null;
                                      pickedImageName = null;
                                      imageUrlController.text = preset.cdnUrl;
                                    });
                                  }),
                                  icon: const Icon(Icons.fastfood_outlined, size: 14),
                                  label: const Text('Presets'),
                                ),
                                if (pickedImageBytes != null || selectedPresetAsset != null || imageUrlController.text.isNotEmpty)
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                      visualDensity: VisualDensity.compact,
                                      foregroundColor: Colors.red,
                                      textStyle: const TextStyle(fontSize: 10),
                                    ),
                                    onPressed: () {
                                      setDialogState(() {
                                        pickedImageBytes = null;
                                        pickedImageName = null;
                                        selectedPresetAsset = null;
                                        selectedPresetUrl = null;
                                        imageUrlController.clear();
                                      });
                                    },
                                    child: const Text('Remove'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: imageUrlController,
                    decoration: InputDecoration(
                      labelText: 'Image URL (optional)',
                      hintText: 'https://images.example.com/item.jpg',
                      isDense: true,
                      prefixIcon: const Icon(Icons.link_rounded, size: 16),
                      suffixIcon: imageUrlController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 14),
                              onPressed: () => setDialogState(() => imageUrlController.clear()),
                            )
                          : null,
                    ),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Item Name *'),
                  ),
                  const SizedBox(height: 12),
                  const Text('Category *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: categories.any((c) => c['id'].toString() == selectedCatId)
                        ? selectedCatId
                        : (categories.isNotEmpty ? categories.first['id'].toString() : null),
                    items: categories.map((c) {
                      return DropdownMenuItem(
                        value: c['id'].toString(),
                        child: Text(c['name']?.toString() ?? 'Category', style: const TextStyle(fontSize: 12)),
                      );
                    }).toList(),
                    onChanged: (val) => setDialogState(() => selectedCatId = val ?? selectedCatId),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: priceController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Base Price (₹) *'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: discountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Discount Price (₹)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Food Type', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.body)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              value: selectedFoodType,
                              items: const [
                                DropdownMenuItem(value: 'VEG', child: Text('Veg', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'NON_VEG', child: Text('Non-Veg', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'VEGAN', child: Text('Vegan', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'EGG', child: Text('Egg', style: TextStyle(fontSize: 12))),
                              ],
                              onChanged: (val) => setDialogState(() => selectedFoodType = val ?? selectedFoodType),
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
                              value: selectedSpiceLevel,
                              items: const [
                                DropdownMenuItem(value: 'NONE', child: Text('None', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'MILD', child: Text('Mild', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'MEDIUM', child: Text('Medium', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'HOT', child: Text('Hot', style: TextStyle(fontSize: 12))),
                                DropdownMenuItem(value: 'EXTRA_HOT', child: Text('Extra Hot', style: TextStyle(fontSize: 12))),
                              ],
                              onChanged: (val) => setDialogState(() => selectedSpiceLevel = val ?? selectedSpiceLevel),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Available for order'),
                      Switch.adaptive(
                        value: isAvailable,
                        activeColor: AppColors.success,
                        onChanged: (val) => setDialogState(() => isAvailable = val),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isUploadingImage
                  ? null
                  : () async {
                      final name = nameController.text.trim();
                      final price = double.tryParse(priceController.text.trim());
                      if (name.isEmpty || price == null || price <= 0) {
                        showAppMessage(context, 'Please enter a valid item name and price.');
                        return;
                      }
                      if (item.id == null) {
                        showAppMessage(context, 'Cannot update item without server ID.');
                        return;
                      }
                      final discount = double.tryParse(discountController.text.trim());
                      final settings = context.read<SettingsProvider>();
                      final operations = context.read<RestaurantOperationsProvider>();
                      final version = (settings.restaurant?['version'] as num?)?.toInt() ?? 0;

                      setDialogState(() => isUploadingImage = true);

                      String? finalImageUrl = imageUrlController.text.trim().isNotEmpty
                          ? imageUrlController.text.trim()
                          : (selectedPresetUrl ?? item.imageUrl);

                      if (pickedImageBytes != null && pickedImageName != null) {
                        final uploadedUrl = await operations.uploadMenuImage(
                          pickedImageBytes!,
                          pickedImageName!,
                        );
                        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
                          finalImageUrl = uploadedUrl;
                        }
                      }

                      if (finalImageUrl != null && finalImageUrl.isEmpty) {
                        finalImageUrl = null;
                      }
                      if (finalImageUrl != null &&
                          !finalImageUrl.startsWith('http://') &&
                          !finalImageUrl.startsWith('https://')) {
                        finalImageUrl = null;
                      }

                      final body = {
                        'restaurantVersion': version,
                        'categoryId': selectedCatId,
                        'name': name,
                        'description': descController.text.trim(),
                        'basePrice': price,
                        if (discount != null && discount < price) 'discountPrice': discount,
                        'foodType': selectedFoodType,
                        'spiceLevel': selectedSpiceLevel,
                        'imageUrl': finalImageUrl,
                        'available': isAvailable,
                        'preOrderAvailable': true,
                        'takeawayAvailable': true,
                        'diniTicketPreOrderAvailable': true,
                        'preparationTimeMinutes': item.preparationTimeMinutes,
                        'featured': false,
                        'displayOrder': 0,
                        'variants': [],
                        'addons': [],
                      };

                      final success = await operations.updateMenuItemFull(item.id!, body);
                      if (mounted) {
                        if (success) {
                          showAppMessage(context, 'Item "$name" updated successfully.');
                        } else {
                          showAppMessage(context, 'Failed to update menu item.');
                        }
                      }
                      if (mounted) Navigator.pop(dialogContext);
                    },
              child: isUploadingImage
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
    // Controllers are scoped to the dialog route. Do not dispose them here:
    // showDialog completes while the web route can still be running its reverse
    // animation, and TextField may briefly rebuild with the same controller.
  }

  Future<void> _showDeleteItemDialog(BuildContext context, MenuItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Menu Item'),
        content: Text('Are you sure you want to delete "${item.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      if (item.id == null) {
        showAppMessage(context, 'Cannot delete item without server ID.');
        return;
      }
      final settings = context.read<SettingsProvider>();
      final operations = context.read<RestaurantOperationsProvider>();
      final version = (settings.restaurant?['version'] as num?)?.toInt() ?? 0;
      final success = await operations.deleteMenuItem(item.id!, version);
      if (mounted) {
        if (success) {
          showAppMessage(context, 'Item "${item.name}" deleted successfully.');
        } else {
          showAppMessage(context, 'Failed to delete menu item.');
        }
      }
    }
  }

  Widget _buildDialogImagePreview({
    Uint8List? pickedBytes,
    String? presetAsset,
    String? presetUrl,
    String? urlText,
    String? fallbackAsset,
  }) {
    if (pickedBytes != null) {
      return Image.memory(pickedBytes, fit: BoxFit.cover);
    }
    if (presetAsset != null && presetAsset.isNotEmpty) {
      return Image.asset(presetAsset, fit: BoxFit.cover);
    }
    if (urlText != null &&
        urlText.isNotEmpty &&
        (urlText.startsWith('http://') || urlText.startsWith('https://'))) {
      return Image.network(
        urlText,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Center(
          child: Icon(Icons.broken_image_outlined, color: AppColors.muted, size: 28),
        ),
      );
    }
    if (presetUrl != null && presetUrl.isNotEmpty) {
      return Image.network(
        presetUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Center(
          child: Icon(Icons.fastfood_outlined, color: AppColors.primary, size: 28),
        ),
      );
    }
    if (fallbackAsset != null && fallbackAsset.isNotEmpty) {
      return Image.asset(fallbackAsset, fit: BoxFit.cover);
    }
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_a_photo_outlined, color: AppColors.primary, size: 24),
        SizedBox(height: 4),
        Text(
          'Add Photo',
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  void _openFoodPresetPicker(
    BuildContext context,
    ValueChanged<FoodImagePreset> onSelect,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Select Food Photo Preset',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Flexible(
              child: GridView.builder(
                shrinkWrap: true,
                itemCount: _kFoodPresets.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.95,
                ),
                itemBuilder: (c, idx) {
                  final preset = _kFoodPresets[idx];
                  return InkWell(
                    onTap: () {
                      onSelect(preset);
                      Navigator.pop(ctx);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(7),
                              ),
                              child: Image.asset(
                                preset.asset,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Image.network(
                                  preset.cdnUrl,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Text(
                              preset.label,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddCategoryDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Category'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Category name *', hintText: 'e.g. Desserts')),
            const SizedBox(height: 12),
            TextField(controller: descController, decoration: const InputDecoration(labelText: 'Description', hintText: 'Category description')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                final session = context.read<OwnerSessionProvider>();
                final settings = context.read<SettingsProvider>();
                final success = await settings.addMenuCategory(
                  token: session.token!,
                  restaurantId: session.session!.restaurantId.toString(),
                  body: {
                    'name': name,
                    'description': descController.text.trim(),
                    'displayOrder': settings.menuCategories?.length ?? 0,
                    'active': true,
                    'restaurantVersion': settings.restaurant?['version'] ?? 0,
                  },
                );
                if (mounted) {
                  if (success) {
                    showAppMessage(context, 'Category "$name" added.');
                  } else {
                    showAppMessage(context, settings.error ?? 'Failed to add category.');
                  }
                }
              }
              if (mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    // Controllers are scoped to the dialog route. Do not dispose them here:
    // showDialog completes while the web route can still be running its reverse
    // animation, and TextField may briefly rebuild with the same controller.
  }
}

class _MenuMetricGrid extends StatelessWidget {
  const _MenuMetricGrid({
    required this.total,
    required this.available,
    required this.unavailable,
    required this.outOfStock,
    required this.onOpenCategories,
  });

  final int total;
  final int available;
  final int unavailable;
  final int outOfStock;
  final VoidCallback onOpenCategories;

  @override
  Widget build(BuildContext context) {
    final metrics = <({String label, int value, IconData icon, Color color})>[
      (label: 'Total Items', value: total, icon: Icons.room_service_outlined, color: AppColors.info),
      (label: 'Available', value: available, icon: Icons.verified_user_outlined, color: AppColors.success),
      (label: 'Unavailable', value: unavailable, icon: Icons.pause_circle_outline_rounded, color: AppColors.warning),
      (label: 'Categories', value: 0, icon: Icons.category_outlined, color: AppColors.primary),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 330 ? 2 : 4;
        final width = (constraints.maxWidth - (columns - 1) * 7) / columns;
        return Wrap(
          spacing: 7,
          runSpacing: 7,
          children: metrics
              .map(
                (metric) => SizedBox(
                  width: width,
                  height: 88,
                  child: MetricCard(
                    icon: metric.icon,
                    label: metric.label,
                    value: metric.label == 'Categories' ? 'Manage' : '${metric.value}',
                    color: metric.color,
                    onTap: metric.label == 'Categories' ? onOpenCategories : null,
                  ),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _MenuListCard extends StatelessWidget {
  const _MenuListCard({
    required this.item,
    required this.onToggle,
    required this.onServiceToggle,
    this.onEdit,
    this.onDelete,
  });

  final MenuItemModel item;
  final ValueChanged<bool> onToggle;
  final void Function(BusinessService service, bool enabled) onServiceToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final enabled = item.availability == MenuAvailability.available;
    final isVeg = item.foodType == 'VEG' || item.foodType == 'VEGAN';
    return SurfaceCard(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: _MenuItemThumbnail(item: item, width: 72, height: 72),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Veg / Non-Veg indicator
                    Container(
                      width: 13,
                      height: 13,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        border: Border.all(color: isVeg ? Colors.green : Colors.red, width: 1.5),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: isVeg ? Colors.green : Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        item.name,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: item.availability.color, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        item.availability.label,
                        style: TextStyle(fontSize: 9, color: item.availability.color),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(item.category, style: const TextStyle(fontSize: 9, color: AppColors.primary, fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(item.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: AppColors.body)),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 4,
                  runSpacing: 3,
                  children: BusinessService.values.map((service) {
                    final isAvail = item.availableFor(service);
                    return InkWell(
                      onTap: () => onServiceToggle(service, !isAvail),
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                        decoration: BoxDecoration(
                          color: isAvail ? AppColors.successSoft : AppColors.canvas,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: isAvail ? AppColors.success : AppColors.border),
                        ),
                        child: Text(
                          service == BusinessService.dineIn ? 'Dine-In' : service.label,
                          style: TextStyle(fontSize: 7, color: isAvail ? AppColors.success : AppColors.body),
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('₹${item.price}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
              if (item.discountPrice != null && item.discountPrice! < item.price)
                Text('₹${item.discountPrice}', style: const TextStyle(fontSize: 9, decoration: TextDecoration.lineThrough, color: AppColors.muted)),
              Switch.adaptive(value: enabled, activeColor: AppColors.success, onChanged: onToggle),
            ],
          ),
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.more_vert_rounded, size: 18),
            onSelected: (value) {
              if (value == 'Edit') onEdit?.call();
              if (value == 'Delete') onDelete?.call();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'Edit', child: Text('Edit')),
              PopupMenuItem(value: 'Delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuGridCard extends StatelessWidget {
  const _MenuGridCard({
    required this.item,
    required this.onToggle,
    required this.onServiceToggle,
    this.onEdit,
    this.onDelete,
  });

  final MenuItemModel item;
  final ValueChanged<bool> onToggle;
  final void Function(BusinessService service, bool enabled) onServiceToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final enabled = item.availability == MenuAvailability.available;
    final isVeg = item.foodType == 'VEG' || item.foodType == 'VEGAN';
    return SurfaceCard(
      padding: const EdgeInsets.all(9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: _MenuItemThumbnail(item: item, width: double.infinity, height: double.infinity),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: isVeg ? Colors.green : Colors.red, width: 1.5),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: isVeg ? Colors.green : Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 16, color: Colors.white),
                    onSelected: (val) {
                      if (val == 'edit') onEdit?.call();
                      if (val == 'delete') onDelete?.call();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
          Text(item.category, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, color: AppColors.primary)),
          Row(
            children: [
              Expanded(child: Text('₹${item.price}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink))),
              Transform.scale(scale: 0.75, child: Switch.adaptive(value: enabled, activeColor: AppColors.success, onChanged: onToggle)),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoriesTabView extends StatelessWidget {
  const _CategoriesTabView({
    required this.categories,
    required this.menuItems,
    required this.onAddCategory,
  });

  final List<dynamic> categories;
  final List<MenuItemModel> menuItems;
  final VoidCallback onAddCategory;

  @override
  Widget build(BuildContext context) {

    int getItemCount(dynamic cat) {
      if (cat is! Map) return 0;
      final catId = cat['id']?.toString();
      final catName = (cat['name'] ?? '').toString().trim().toLowerCase();
      return menuItems.where((item) {
        if (catId != null && item.categoryId != null && item.categoryId == catId) {
          return true;
        }
        if (catName.isNotEmpty && item.category.trim().toLowerCase() == catName) {
          return true;
        }
        return false;
      }).length;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: MetricCard(icon: Icons.grid_view_outlined, label: 'Total Categories', value: '${categories.length}', color: AppColors.primary)),
            const SizedBox(width: 8),
            Expanded(child: MetricCard(icon: Icons.list_alt_outlined, label: 'Total Items', value: '${menuItems.length}', color: AppColors.success)),
            const SizedBox(width: 8),
            Expanded(child: MetricCard(icon: Icons.visibility_outlined, label: 'Active', value: '${categories.where((cat) => cat['active'] == true).length}', color: AppColors.info)),
            const SizedBox(width: 8),
            Expanded(child: MetricCard(icon: Icons.delete_outline_rounded, label: 'Inactive', value: '${categories.where((cat) => cat['active'] != true).length}', color: AppColors.danger)),
          ],
        ),
        const EmptySpace(12),
        if (categories.isEmpty)
          SurfaceCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.category_outlined, size: 36, color: AppColors.muted),
                    const SizedBox(height: 8),
                    const Text('No categories found.', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: onAddCategory,
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Add Category'),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final category = categories[index];
                final name = category['name'] ?? 'Unnamed';
                final itemCount = getItemCount(category);
                final active = category['active'] == true;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Row(
                    children: [

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Text('$itemCount Items', style: const TextStyle(fontSize: 9, color: AppColors.body)),
                                const SizedBox(width: 10),
                                StatusPill(
                                  label: active ? 'Active' : 'Inactive',
                                  color: active ? AppColors.success : AppColors.body,
                                  background: active ? AppColors.successSoft : AppColors.border,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit category',
                        onPressed: () => _editCategoryDialog(context, category),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert_rounded, size: 18),
                        onSelected: (val) {
                          if (val == 'edit') _editCategoryDialog(context, category);
                          if (val == 'toggle') _toggleCategoryStatus(context, category);
                          if (val == 'delete') _deleteCategoryDialog(context, category);
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'toggle', child: Text(active ? 'Deactivate' : 'Activate')),
                          const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  static Future<void> _editCategoryDialog(BuildContext context, Map<String, dynamic> category) async {
    final nameController = TextEditingController(text: category['name'] ?? '');
    final descController = TextEditingController(text: category['description'] ?? '');
    bool isActive = category['active'] == true;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Category'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Category name *')),
              const SizedBox(height: 12),
              TextField(controller: descController, decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Active Status'),
                  Switch.adaptive(
                    value: isActive,
                    activeColor: AppColors.success,
                    onChanged: (val) => setDialogState(() => isActive = val),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isNotEmpty) {
                  final session = context.read<OwnerSessionProvider>();
                  final settings = context.read<SettingsProvider>();
                  final success = await settings.updateMenuCategory(
                    token: session.token!,
                    restaurantId: session.session!.restaurantId.toString(),
                    categoryId: category['id'].toString(),
                    body: {
                      'name': name,
                      'description': descController.text.trim(),
                      'displayOrder': category['displayOrder'] ?? 0,
                      'active': isActive,
                      'restaurantVersion': settings.restaurant?['version'] ?? 0,
                    },
                  );
                  if (context.mounted) {
                    if (success) {
                      showAppMessage(context, 'Category "$name" updated.');
                    } else {
                      showAppMessage(context, settings.error ?? 'Failed to update category.');
                    }
                  }
                }
                if (context.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    // Controllers are scoped to the dialog route. Do not dispose them here:
    // showDialog completes while the web route can still be running its reverse
    // animation, and TextField may briefly rebuild with the same controller.
  }

  static Future<void> _toggleCategoryStatus(BuildContext context, Map<String, dynamic> category) async {
    final session = context.read<OwnerSessionProvider>();
    final settings = context.read<SettingsProvider>();
    final newActive = !(category['active'] == true);
    final success = await settings.updateMenuCategory(
      token: session.token!,
      restaurantId: session.session!.restaurantId.toString(),
      categoryId: category['id'].toString(),
      body: {
        'name': category['name'] ?? '',
        'description': category['description'] ?? '',
        'displayOrder': category['displayOrder'] ?? 0,
        'active': newActive,
        'restaurantVersion': settings.restaurant?['version'] ?? 0,
      },
    );
    if (context.mounted) {
      if (success) {
        showAppMessage(context, 'Category is now ${newActive ? 'active' : 'inactive'}.');
      } else {
        showAppMessage(context, settings.error ?? 'Failed to toggle category.');
      }
    }
  }

  static Future<void> _deleteCategoryDialog(BuildContext context, Map<String, dynamic> category) async {
    final name = category['name'] ?? 'this category';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text('Are you sure you want to delete "$name"? If it contains items, you must delete or reassign them first.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final session = context.read<OwnerSessionProvider>();
      final settings = context.read<SettingsProvider>();
      final success = await settings.deleteMenuCategory(
        token: session.token!,
        restaurantId: session.session!.restaurantId.toString(),
        categoryId: category['id'].toString(),
        restaurantVersion: (settings.restaurant?['version'] as num?)?.toInt() ?? 0,
      );
      if (context.mounted) {
        if (success) {
          showAppMessage(context, 'Category "$name" deleted.');
        } else {
          showAppMessage(
            context,
            settings.error ?? 'Cannot delete category with items. Please remove or move items first.',
          );
        }
      }
    }
  }
}

class _MenuItemThumbnail extends StatelessWidget {
  const _MenuItemThumbnail({
    required this.item,
    this.width,
    this.height,
  });

  final MenuItemModel item;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final url = item.imageUrl?.trim();
    if (url != null && url.isNotEmpty) {
      if (url.startsWith('http://') || url.startsWith('https://')) {
        return Image.network(
          url,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            item.asset,
            width: width,
            height: height,
            fit: BoxFit.cover,
          ),
        );
      } else if (url.startsWith('assets/')) {
        return Image.asset(
          url,
          width: width,
          height: height,
          fit: BoxFit.cover,
        );
      }
    }
    return Image.asset(
      item.asset,
      width: width,
      height: height,
      fit: BoxFit.cover,
    );
  }
}

String _getCategoryAsset(String name) {
  final n = name.toLowerCase();
  if (n.contains('soup')) return 'assets/images/tomato_soup.png';
  if (n.contains('biryani') || n.contains('rice')) return 'assets/images/veg_biryani.png';
  if (n.contains('paneer') || n.contains('tikka') || n.contains('starter') || n.contains('veg')) {
    return 'assets/images/paneer_tikka.png';
  }
  if (n.contains('chicken') || n.contains('curry') || n.contains('non')) {
    return 'assets/images/butter_chicken.png';
  }
  if (n.contains('dessert') || n.contains('sweet') || n.contains('cake')) {
    return 'assets/images/chocolate_cake.png';
  }
  if (n.contains('drink') || n.contains('beverage') || n.contains('juice') || n.contains('soda')) {
    return 'assets/images/lime_soda.png';
  }
  if (n.contains('bread') || n.contains('roti') || n.contains('naan')) {
    return 'assets/images/breads.png';
  }
  return 'assets/images/combo_offer.png';
}

class FoodImagePreset {
  final String label;
  final String asset;
  final String cdnUrl;

  const FoodImagePreset({
    required this.label,
    required this.asset,
    required this.cdnUrl,
  });
}

const List<FoodImagePreset> _kFoodPresets = [
  FoodImagePreset(
    label: 'Veg Biryani',
    asset: 'assets/images/veg_biryani.png',
    cdnUrl: 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Butter Chicken',
    asset: 'assets/images/butter_chicken.png',
    cdnUrl: 'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Paneer Tikka',
    asset: 'assets/images/paneer_tikka.png',
    cdnUrl: 'https://images.unsplash.com/photo-1567184109411-b28f27038072?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Tomato Soup',
    asset: 'assets/images/tomato_soup.png',
    cdnUrl: 'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Chocolate Cake',
    asset: 'assets/images/chocolate_cake.png',
    cdnUrl: 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Fresh Lime Soda',
    asset: 'assets/images/lime_soda.png',
    cdnUrl: 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Roti & Breads',
    asset: 'assets/images/breads.png',
    cdnUrl: 'https://images.unsplash.com/photo-1533777857889-4be7c70b33f7?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Combo Thali',
    asset: 'assets/images/combo_offer.png',
    cdnUrl: 'https://images.unsplash.com/photo-1610057099443-fde8c4d50f91?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Pizza',
    asset: 'assets/images/restaurant.png',
    cdnUrl: 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Burger',
    asset: 'assets/images/restaurant.png',
    cdnUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Crispy Dosa',
    asset: 'assets/images/restaurant.png',
    cdnUrl: 'https://images.unsplash.com/photo-1668236543090-82eba5ee5976?auto=format&fit=crop&w=600&q=80',
  ),
  FoodImagePreset(
    label: 'Hot Coffee',
    asset: 'assets/images/restaurant.png',
    cdnUrl: 'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?auto=format&fit=crop&w=600&q=80',
  ),
];

