import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/settings/state/settings_provider.dart';
import '../../widgets/ui_components.dart';
import '../../widgets/owner_navigation.dart';

class TakeawayOperationsScreen extends StatefulWidget {
  const TakeawayOperationsScreen({super.key});

  @override
  State<TakeawayOperationsScreen> createState() => _TakeawayOperationsScreenState();
}

class _TakeawayOperationsScreenState extends State<TakeawayOperationsScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _enabled = false;
  bool _regularTakeawayEnabled = false;
  bool _onTheWayEnabled = false;
  bool _acceptCash = false;
  bool _acceptOnlinePayment = false;

  final _minOrderAmountController = TextEditingController();
  final _avgPrepTimeController = TextEditingController();
  final _maxAdvanceOrderController = TextEditingController();

  bool _isInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      _loadSettings();
      _isInit = true;
    }
  }

  void _loadSettings() {
    final settings = context.read<SettingsProvider>();
    final restaurant = settings.restaurant;
    
    if (restaurant != null) {
      final takeaway = restaurant['takeawaySettings'] as Map<String, dynamic>? ?? {};
      
      setState(() {
        _enabled = takeaway['enabled'] == true;
        _regularTakeawayEnabled = takeaway['regularTakeawayEnabled'] == true;
        _onTheWayEnabled = takeaway['onTheWayEnabled'] == true;
        _acceptCash = takeaway['acceptCash'] == true;
        _acceptOnlinePayment = takeaway['acceptOnlinePayment'] == true;
        
        _minOrderAmountController.text = (takeaway['minimumOrderAmount'] ?? 0).toString();
        _avgPrepTimeController.text = (takeaway['averagePreparationMinutes'] ?? 15).toString();
        _maxAdvanceOrderController.text = (takeaway['maximumAdvanceOrderMinutes'] ?? 60).toString();
      });
    }
  }

  @override
  void dispose() {
    _minOrderAmountController.dispose();
    _avgPrepTimeController.dispose();
    _maxAdvanceOrderController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;
    
    final settings = context.read<SettingsProvider>();
    final session = context.read<OwnerSessionProvider>();
    
    final currentRestaurant = settings.restaurant;
    if (currentRestaurant == null || session.token == null) return;

    final body = <String, dynamic>{
      'version': currentRestaurant['version'] ?? 0,
      'enabled': _enabled,
      'regularTakeawayEnabled': _regularTakeawayEnabled,
      'onTheWayEnabled': _onTheWayEnabled,
      'minimumOrderAmount': double.tryParse(_minOrderAmountController.text) ?? 0.0,
      'averagePreparationMinutes': int.tryParse(_avgPrepTimeController.text) ?? 15,
      'maximumAdvanceOrderMinutes': int.tryParse(_maxAdvanceOrderController.text) ?? 60,
      'acceptCash': _acceptCash,
      'acceptOnlinePayment': _acceptOnlinePayment,
    };

    final success = await settings.updateTakeawaySettings(
      token: session.token!,
      restaurantId: currentRestaurant['id'] ?? currentRestaurant['restaurantId'],
      body: body,
    );

    if (!mounted) return;

    if (success) {
      showAppMessage(context, 'Takeaway settings saved successfully.');
      Navigator.of(context).pop();
    } else {
      showAppMessage(context, 'Failed to save takeaway settings: ${settings.error}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isSaving = settings.isSaving;

    return DetailPageScaffold(
      onRootSelected: (index) {},
      currentIndex: 0,
      body: PageFrame(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppHeader(
                title: 'Takeaway Operations',
                subtitle: 'Manage regular and On-the-Way takeaway preferences',
                showBack: true,
              ),
              const EmptySpace(24),
              
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: const Text('Enable Takeaway Service', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                subtitle: const Text('Turn takeaway ordering on or off for this restaurant.', style: TextStyle(fontSize: 10, color: AppColors.body)),
                value: _enabled,
                onChanged: (val) => setState(() => _enabled = val),
              ),
              const Divider(),
              const EmptySpace(12),

              if (_enabled) ...[
                const Text('Order Types', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const EmptySpace(12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.primary,
                  title: const Text('Regular Takeaway', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  subtitle: const Text('Customers collect orders from the counter.', style: TextStyle(fontSize: 10, color: AppColors.body)),
                  value: _regularTakeawayEnabled,
                  onChanged: (val) => setState(() => _regularTakeawayEnabled = val ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.primary,
                  title: const Text('On-the-Way Takeaway', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  subtitle: const Text('Customers arrive for kerbside collection.', style: TextStyle(fontSize: 10, color: AppColors.body)),
                  value: _onTheWayEnabled,
                  onChanged: (val) => setState(() => _onTheWayEnabled = val ?? false),
                ),
                const EmptySpace(24),

                const Text('Operational Limits', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const EmptySpace(12),
                TextFormField(
                  controller: _minOrderAmountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
                  decoration: const InputDecoration(
                    labelText: 'Minimum Order Amount (₹)',
                    prefixIcon: Icon(Icons.currency_rupee, size: 16),
                  ),
                  validator: (v) {
                    final val = double.tryParse(v ?? '');
                    if (val == null || val < 0) return 'Enter a valid amount';
                    return null;
                  },
                ),
                const EmptySpace(16),
                TextFormField(
                  controller: _avgPrepTimeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Average Preparation Time (minutes)',
                    prefixIcon: Icon(Icons.timer_outlined, size: 16),
                  ),
                  validator: (v) {
                    final val = int.tryParse(v ?? '');
                    if (val == null || val < 1 || val > 1440) return 'Enter minutes between 1 and 1440';
                    return null;
                  },
                ),
                const EmptySpace(16),
                TextFormField(
                  controller: _maxAdvanceOrderController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Max Advance Order Time (minutes)',
                    prefixIcon: Icon(Icons.update_outlined, size: 16),
                  ),
                  validator: (v) {
                    final val = int.tryParse(v ?? '');
                    if (val == null || val < 1 || val > 10080) return 'Enter minutes between 1 and 10080';
                    return null;
                  },
                ),
                const EmptySpace(24),

                const Text('Payment Methods', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const EmptySpace(12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.primary,
                  title: const Text('Accept Cash on Collection', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  value: _acceptCash,
                  onChanged: (val) => setState(() => _acceptCash = val),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.primary,
                  title: const Text('Accept Online Payment', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  value: _acceptOnlinePayment,
                  onChanged: (val) => setState(() => _acceptOnlinePayment = val),
                ),
              ],
              
              const EmptySpace(32),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: isSaving ? null : _saveSettings,
                  child: isSaving 
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                    : const Text('Save Settings'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
