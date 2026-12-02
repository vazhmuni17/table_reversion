import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/restaurant_onboarding_model.dart';
import '../../provider/onboarding_provider.dart';

class TeamAccessStep extends StatelessWidget {
  const TeamAccessStep({super.key});

  Future<void> _addStaff(
    BuildContext context,
    OnboardingProvider provider,
  ) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final email = TextEditingController();

    String role = 'Manager';

    final permissions = <String>{};

    final availablePermissions = [
      'Manage Bookings',
      'Manage Tables',
      'Manage Takeaway',
      'Manage Menu',
      'View Earnings',
      'Manage Staff',
      'View Reports',
    ];

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add Team Member'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                    ),
                  ),

                  const SizedBox(height: 14),

                  TextField(
                    controller: phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                    ),
                  ),

                  const SizedBox(height: 14),

                  TextField(
                    controller: email,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                    ),
                  ),

                  const SizedBox(height: 14),

                  DropdownButtonFormField<String>(
                    initialValue: role,
                    decoration: const InputDecoration(
                      labelText: 'Role',
                    ),
                    items: const [
                      'Manager',
                      'Receptionist',
                      'Waiter',
                      'Kitchen Staff',
                      'Accountant',
                    ]
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(item),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => role = value);
                      }
                    },
                  ),

                  const SizedBox(height: 20),

                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Permissions',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  ...availablePermissions.map(
                    (permission) => Material(
                      color: Colors.transparent,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(permission),
                        value: permissions.contains(permission),
                        activeColor: AppColors.onboardingOrange,
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              permissions.add(permission);
                            } else {
                              permissions.remove(permission);
                            }
                          });
                        },
                      ),
                    ),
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

                provider.addStaff(
                  StaffMemberModel(
                    name: name.text.trim(),
                    phone: phone.text.trim(),
                    email: email.text.trim(),
                    role: role,
                    permissions: permissions.toList(),
                  ),
                );

                Navigator.pop(dialogContext);
              },
              child: const Text('Add Member'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final staff = provider.data.staff;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 11 of 12',
          style: TextStyle(
            color: AppColors.onboardingOrange,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 7),

        const Text(
          'Add your team',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 5),

        const Text(
          'Invite staff members and control what they can access.',
          style: TextStyle(color: AppColors.textSecondary),
        ),

        const SizedBox(height: 25),

        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            onPressed: () => _addStaff(context, provider),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add Team Member'),
          ),
        ),

        const SizedBox(height: 20),

        if (staff.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 70),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.groups_outlined,
                  size: 65,
                  color: AppColors.onboardingOrange,
                ),
                const SizedBox(height: 15),
                const Text(
                  'No team members yet',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                ElevatedButton.icon(
                  onPressed: () => _addStaff(context, provider),
                  icon: const Icon(Icons.add),
                  label: const Text('Add First Member'),
                ),
              ],
            ),
          )
        else
          ...staff.asMap().entries.map((entry) {
            final index = entry.key;
            final member = entry.value;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: AppColors.lightGold,
                    child: Text(
                      member.name.isEmpty
                          ? '?'
                          : member.name.substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.darkGold,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(width: 15),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${member.role} • ${member.email}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightGold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${member.permissions.length} permissions',
                    ),
                  ),

                  IconButton(
                    onPressed: () {
                      provider.data.staff.removeAt(index);
                      provider.refresh();
                    },
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            );
          }),

        const SizedBox(height: 30),

        PrimaryButton(
          text: 'SAVE & CONTINUE',
          trailingIcon: Icons.arrow_forward,
          onPressed: provider.nextStep,
        ),
      ],
    );
  }
}