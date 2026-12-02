import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/restaurant_onboarding_model.dart';
import '../../provider/onboarding_provider.dart';

class MenuSetupStep extends StatelessWidget {
  const MenuSetupStep({super.key});

  Future<void> _addCategory(
    BuildContext context,
    OnboardingProvider provider,
  ) async {
    final controller = TextEditingController();

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Menu Category', style: TextStyle(fontSize: 18)),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Category Name',
            hintText: 'Example: Burgers',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;

              provider.addMenuCategory(
                MenuCategoryModel(name: controller.text.trim()),
              );

              Navigator.pop(dialogContext);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _addItem(
    BuildContext context,
    OnboardingProvider provider,
    MenuCategoryModel category,
  ) async {
    final name = TextEditingController();
    final description = TextEditingController();
    final price = TextEditingController();

    bool vegetarian = true;
    bool dineIn = true;
    bool takeaway = true;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Add ${category.name} Item', style: const TextStyle(fontSize: 18)),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  TextField(
                    controller: name,
                    decoration:
                        const InputDecoration(labelText: 'Item Name'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: description,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Price ₹'),
                  ),
                  const SizedBox(height: 10),

                  SwitchListTile(
                    dense: true,
                    title: const Text('Vegetarian', style: TextStyle(fontSize: 12)),
                    value: vegetarian,
                    onChanged: (value) =>
                        setState(() => vegetarian = value),
                  ),

                  SwitchListTile(
                    dense: true,
                    title: const Text('Available for Dine-In', style: TextStyle(fontSize: 12)),
                    value: dineIn,
                    onChanged: (value) => setState(() => dineIn = value),
                  ),

                  SwitchListTile(
                    dense: true,
                    title: const Text('Available for Takeaway', style: TextStyle(fontSize: 12)),
                    value: takeaway,
                    onChanged: (value) =>
                        setState(() => takeaway = value),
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
            ElevatedButton(
              onPressed: () {
                if (name.text.trim().isEmpty) return;

                category.items.add(
                  MenuItemModel(
                    name: name.text.trim(),
                    description: description.text.trim(),
                    price: double.tryParse(price.text) ?? 0,
                    category: category.name,
                    vegetarian: vegetarian,
                    dineIn: dineIn,
                    takeaway: takeaway,
                  ),
                );

                provider.refresh();
                Navigator.pop(dialogContext);
              },
              child: const Text('Add Item'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final categories = provider.data.menuCategories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 8 of 12',
          style: TextStyle(
            color: AppColors.onboardingOrange,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),

        const SizedBox(height: 5),

        const Text(
          'Add your menu',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 4),

        const Text(
          'Create categories and add food items available for dine-in and takeaway.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),

        const SizedBox(height: 18),

        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ElevatedButton.icon(
              onPressed: () => _addCategory(context, provider),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Category', style: TextStyle(fontSize: 12)),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.upload_file_outlined, size: 16),
              label: const Text('Import Menu', style: TextStyle(fontSize: 12)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        if (categories.isEmpty)
          _emptyMenu(context, provider)
        else
          ...categories.map(
            (category) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ExpansionTile(
                initiallyExpanded: true,
                title: Text(
                  category.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: Text('${category.items.length} items', style: const TextStyle(fontSize: 11)),
                trailing: ElevatedButton.icon(
                  onPressed: () => _addItem(context, provider, category),
                  icon: const Icon(Icons.add, size: 15),
                  label: const Text('Add Item', style: TextStyle(fontSize: 11)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                ),
                children: [
                  if (category.items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(18),
                      child: Text(
                        'No items in this category.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ),

                  ...category.items.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;

                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 14,
                        backgroundColor: AppColors.lightGold,
                        child: Icon(
                          item.vegetarian
                              ? Icons.eco_outlined
                              : Icons.restaurant,
                          color: item.vegetarian
                              ? Colors.green
                              : AppColors.onboardingOrange,
                          size: 14,
                        ),
                      ),
                      title: Text(
                        item.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(item.description, style: const TextStyle(fontSize: 11)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '₹${item.price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              category.items.removeAt(index);
                              provider.refresh();
                            },
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

        const SizedBox(height: 22),

        PrimaryButton(
          text: 'SAVE & CONTINUE',
          trailingIcon: Icons.arrow_forward,
          onPressed: provider.nextStep,
        ),
      ],
    );
  }

  Widget _emptyMenu(
    BuildContext context,
    OnboardingProvider provider,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 45),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.restaurant_menu,
            size: 48,
            color: AppColors.onboardingOrange,
          ),
          const SizedBox(height: 12),
          const Text(
            'Start building your menu',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => _addCategory(context, provider),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Create First Category', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}