import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/owner_navigation_config.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/settings/state/settings_provider.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';

import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';

class MenuCategoriesScreen extends StatefulWidget {
  const MenuCategoriesScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<MenuCategoriesScreen> createState() => _MenuCategoriesScreenState();
}

class _MenuCategoriesScreenState extends State<MenuCategoriesScreen> {
  int _tab = 0;

  List<dynamic> get _visible {
    final settings = context.watch<SettingsProvider>();
    final categories = settings.menuCategories ?? [];
    if (_tab == 1) return categories.where((item) => item['active'] == true).toList();
    if (_tab == 2) return categories.where((item) => item['active'] != true).toList();
    return categories;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final operations = context.watch<RestaurantOperationsProvider>();
    final menuItems = operations.menuItems;
    final categories = settings.menuCategories ?? [];
    final visible = _visible;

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

    return DetailPageScaffold(
      currentModule: OwnerModule.menu,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Keep the page title and actions in separate rows on 360dp phones.
            Row(children: [
              IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back)),
              const Expanded(child: Text('Menu Categories', maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
            ]),
            const Text('Manage your menu categories (CRUD)',
                style: TextStyle(fontSize: 12, color: AppColors.body)),
            const SizedBox(height: 10),
            Row(children: [
              IconButton(onPressed: () => showAppMessage(context, 'Search categories.'),
                  icon: const Icon(Icons.search_rounded, size: 21)),
              const Spacer(),
              PrimaryButton(label: 'Add Category', icon: Icons.add_rounded,
                  expanded: false, onPressed: () => _addCategory(context)),
            ]),
            const EmptySpace(15),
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
            const EmptySpace(14),
            Row(
              children: List.generate(3, (index) {
                const labels = ['All Categories', 'Active', 'Inactive'];
                final selected = index == _tab;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _tab = index),
                    child: Container(
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: selected ? AppColors.primary : AppColors.border, width: selected ? 2 : 1))),
                      child: Text(labels[index], style: TextStyle(fontSize: 11, color: selected ? AppColors.primary : AppColors.body, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
                    ),
                  ),
                );
              }),
            ),
            const EmptySpace(10),
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: visible.length,
                onReorder: (oldIndex, newIndex) {
                  if (_tab != 0) {
                    showAppMessage(context, 'Switch to All Categories to reorder.');
                    return;
                  }
                  showAppMessage(context, 'Category order updated.');
                },
                itemBuilder: (context, index) {
                  final category = visible[index];
                  final name = category['name'] ?? 'Unnamed';
                  final itemCount = getItemCount(category);
                  final active = category['active'] == true;
                  return Column(
                    key: ValueKey(category['id']),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        child: Row(
                          children: [
                            AppIconBadge(icon: _categoryIcon(name), color: active ? AppColors.primary : AppColors.body, size: 38, iconSize: 19),
                            const SizedBox(width: 12),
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
                                      StatusPill(label: active ? 'Active' : 'Inactive', color: active ? AppColors.success : AppColors.body, background: active ? AppColors.successSoft : AppColors.border),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit category',
                              onPressed: () => _editCategory(context, category),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              style: IconButton.styleFrom(side: const BorderSide(color: AppColors.border)),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert_rounded, size: 18),
                              onSelected: (value) {
                                switch (value) {
                                  case 'edit':
                                    _editCategory(context, category);
                                    break;
                                  case 'toggle':
                                    _toggleVisibility(context, category);
                                    break;
                                  case 'delete':
                                    _deleteCategory(context, category);
                                    break;
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                PopupMenuItem(value: 'toggle', child: Text(active ? 'Deactivate' : 'Activate')),
                                const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                              ],
                            ),
                            ReorderableDragStartListener(index: index, child: const Icon(Icons.drag_indicator_rounded, color: AppColors.muted, size: 20)),
                          ],
                        ),
                      ),
                      if (index != visible.length - 1) const Divider(),
                    ],
                  );
                },
              ),
            ),
            const EmptySpace(12),
            const SurfaceCard(
              backgroundColor: AppColors.peachSoft,
              borderColor: AppColors.peach,
              child: Row(
                children: [
                  AppIconBadge(icon: Icons.info_outline_rounded, color: AppColors.primary),
                  SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Drag and drop categories to sort', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)), Text('The order will be reflected in the customer app', style: TextStyle(fontSize: 9, color: AppColors.body))])),
                  Icon(Icons.drag_indicator_rounded, color: AppColors.body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _categoryIcon(String category) {
    return switch (category) {
      'Soups' => Icons.ramen_dining_outlined,
      'Breads' => Icons.bakery_dining_outlined,
      'Desserts' => Icons.cake_outlined,
      'Beverages' => Icons.local_drink_outlined,
      'Combo Offers' => Icons.card_giftcard_outlined,
      _ => Icons.room_service_outlined,
    };
  }

  Future<void> _addCategory(BuildContext context) async {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Add Category'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Category name *', hintText: 'e.g. Salads')),
            const SizedBox(height: 12),
            TextField(controller: descController, decoration: const InputDecoration(labelText: 'Description', hintText: 'Short description')),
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
                    'imageUrl': null,
                    'displayOrder': settings.menuCategories?.length ?? 0,
                    'active': true,
                    'restaurantVersion': settings.restaurant?['version'] ?? 0,
                  },
                );
                if (mounted) {
                  if (success) {
                    showAppMessage(context, 'Category "$name" added successfully.');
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
      )),
    );
    nameController.dispose();
    descController.dispose();
  }

  Future<void> _editCategory(BuildContext context, Map<String, dynamic> category) async {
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
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Category name *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Active Status'),
                  Switch.adaptive(
                    value: isActive,
                    activeTrackColor: AppColors.successSoft,
                    activeThumbColor: AppColors.success,
                    onChanged: (val) => setDialogState(() => isActive = val),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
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
                  if (mounted) {
                    if (success) {
                      showAppMessage(context, 'Category "$name" updated successfully.');
                    } else {
                      showAppMessage(context, settings.error ?? 'Failed to update category.');
                    }
                  }
                }
                if (mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    descController.dispose();
  }

  Future<void> _toggleVisibility(BuildContext context, Map<String, dynamic> category) async {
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
    if (mounted) {
      if (success) {
        showAppMessage(context, 'Category is now ${newActive ? 'active' : 'inactive'}.');
      } else {
        showAppMessage(context, settings.error ?? 'Failed to toggle status.');
      }
    }
  }

  Future<void> _deleteCategory(BuildContext context, Map<String, dynamic> category) async {
    final name = category['name'] ?? 'this category';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text('Are you sure you want to delete "$name"? If it contains items, you must delete or reassign them first.'),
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
      final session = context.read<OwnerSessionProvider>();
      final settings = context.read<SettingsProvider>();
      final success = await settings.deleteMenuCategory(
        token: session.token!,
        restaurantId: session.session!.restaurantId.toString(),
        categoryId: category['id'].toString(),
        restaurantVersion: (settings.restaurant?['version'] as num?)?.toInt() ?? 0,
      );
      if (mounted) {
        if (success) {
          showAppMessage(context, 'Category "$name" deleted.');
        } else {
          showAppMessage(
            context,
            settings.error ?? 'Cannot delete category containing items. Remove items first.',
          );
        }
      }
    }
  }
}
