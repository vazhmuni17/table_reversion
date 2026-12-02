import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/restaurant_onboarding_model.dart';
import '../../provider/onboarding_provider.dart';

class TableSetupStep extends StatelessWidget {
  const TableSetupStep({super.key});

  Future<void> _addTable(
    BuildContext context,
    OnboardingProvider provider,
  ) async {
    final tableController = TextEditingController();
    final capacityController = TextEditingController(text: '4');

    String location = 'Indoor';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add Restaurant Table', style: TextStyle(fontSize: 18)),
              content: SizedBox(
                width: 450,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: tableController,
                      decoration: const InputDecoration(
                        labelText: 'Table Number',
                        hintText: 'Example: T01',
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: capacityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Seating Capacity',
                      ),
                    ),

                    const SizedBox(height: 14),

                    DropdownButtonFormField<String>(
                      initialValue: location,
                      decoration: const InputDecoration(
                        labelText: 'Location',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Indoor',
                          child: Text('Indoor'),
                        ),
                        DropdownMenuItem(
                          value: 'Outdoor',
                          child: Text('Outdoor'),
                        ),
                        DropdownMenuItem(
                          value: 'Rooftop',
                          child: Text('Rooftop'),
                        ),
                        DropdownMenuItem(
                          value: 'Private Room',
                          child: Text('Private Room'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => location = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: () {
                    if (tableController.text.trim().isEmpty) return;

                    provider.addTable(
                      RestaurantTableModel(
                        tableNumber: tableController.text.trim(),
                        capacity:
                            int.tryParse(capacityController.text) ?? 4,
                        location: location,
                      ),
                    );

                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Add Table'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final tables = provider.data.tables;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 5 of 12',
          style: TextStyle(
            color: AppColors.onboardingOrange,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),

        const SizedBox(height: 5),

        const Text(
          'Set up your tables',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 4),

        const Text(
          'Configure the tables customers can reserve.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),

        const SizedBox(height: 18),

        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SummaryCard(
                  icon: Icons.table_restaurant,
                  title: 'Total Tables',
                  value: '${tables.length}',
                ),

                const SizedBox(width: 8),

                _SummaryCard(
                  icon: Icons.people_outline,
                  title: 'Total Seats',
                  value:
                      '${tables.fold<int>(0, (sum, table) => sum + table.capacity)}',
                ),
              ],
            ),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _addTable(context, provider),
                  icon: const Icon(Icons.add, size: 15),
                  label: const Text('Add Table', style: TextStyle(fontSize: 11)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 18),

        if (tables.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 50),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.table_restaurant_outlined,
                  size: 48,
                  color: AppColors.onboardingOrange,
                ),
                const SizedBox(height: 10),
                const Text(
                  'No tables added yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Add your first restaurant table to continue.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _addTable(context, provider),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add First Table', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: tables.length,
            gridDelegate:
                const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 320,
              mainAxisExtent: 160,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final table = tables[index];

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.lightGold,
                          child: Text(
                            table.tableNumber,
                            style: const TextStyle(
                              color: AppColors.darkGold,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => provider.removeTable(index),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                            size: 18,
                          ),
                        ),
                      ],
                    ),

                    const Spacer(),

                    Row(
                      children: [
                        const Icon(Icons.people_outline, size: 16),
                        const SizedBox(width: 4),
                        Text('${table.capacity} Seats', style: const TextStyle(fontSize: 12)),
                      ],
                    ),

                    const SizedBox(height: 6),

                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 16),
                        const SizedBox(width: 4),
                        Text(table.location, style: const TextStyle(fontSize: 12)),
                      ],
                    ),

                    const Spacer(),

                    Row(
                      children: [
                        const Text('Available', style: TextStyle(fontSize: 12)),
                        const Spacer(),
                        Switch(
                          value: table.available,
                          activeThumbColor: AppColors.onboardingOrange,
                          onChanged: (value) {
                            table.available = value;
                            provider.refresh();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

        const SizedBox(height: 24),

        PrimaryButton(
          text: 'SAVE & CONTINUE',
          trailingIcon: Icons.arrow_forward,
          onPressed: tables.isEmpty ? null : provider.nextStep,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _SummaryCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.lightGold,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.onboardingOrange, size: 18),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}