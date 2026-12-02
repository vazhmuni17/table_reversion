import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/settings/state/settings_provider.dart';
import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';

class TaxesScreen extends StatefulWidget {
  const TaxesScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<TaxesScreen> createState() => _TaxesScreenState();
}

class _TaxesScreenState extends State<TaxesScreen> {
  final _taxController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _taxController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final settings = context.watch<SettingsProvider>();
      _taxController.text = (settings.taxPercent ?? 0.0).toStringAsFixed(2);
      _initialized = true;
    }
  }

  Future<void> _saveTax() async {
    final taxValue = double.tryParse(_taxController.text.trim()) ?? 0.0;
    if (taxValue < 0 || taxValue > 100) {
      showAppMessage(context, 'Tax must be between 0 and 100');
      return;
    }

    final session = context.read<OwnerSessionProvider>();
    final settings = context.read<SettingsProvider>();

    final success = await settings.updateOrderTaxPolicy(
      token: session.token!,
      restaurantId: session.session!.restaurantId.toString(),
      taxPercent: taxValue,
    );

    if (success && mounted) {
      showAppMessage(context, 'Tax policy updated successfully.');
      Navigator.pop(context);
    } else if (mounted) {
      showAppMessage(context, settings.errorMessage ?? 'Failed to update tax policy.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return DetailPageScaffold(
      currentIndex: 0,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(
              title: 'Taxes & Charges',
              subtitle: 'Manage your order tax policy',
              showBack: true,
            ),
            const EmptySpace(15),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Order Tax Policy', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  const SizedBox(height: 5),
                  const Text('Configure the tax percentage applied to all orders.', style: TextStyle(fontSize: 12, color: AppColors.body)),
                  const SizedBox(height: 20),
                  LabelField(
                    label: 'Tax Percentage (%)',
                    hint: 'e.g. 5.00',
                    controller: _taxController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: PrimaryButton(
                      label: settings.isSaving ? 'Saving...' : 'Save Changes',
                      onPressed: settings.isSaving ? null : _saveTax,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
