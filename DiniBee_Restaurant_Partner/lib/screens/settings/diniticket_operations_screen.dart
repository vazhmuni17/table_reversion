import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/settings/state/settings_provider.dart';
import '../../widgets/ui_components.dart';
import '../../widgets/owner_navigation.dart';

class DiniTicketOperationsScreen extends StatefulWidget {
  const DiniTicketOperationsScreen({super.key});

  @override
  State<DiniTicketOperationsScreen> createState() => _DiniTicketOperationsScreenState();
}

class _DiniTicketOperationsScreenState extends State<DiniTicketOperationsScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _enabled = false;
  bool _allowPreOrder = false;
  bool _allowRemoteJoin = false;
  bool _autoExpireTickets = false;

  final _maxQueueSizeController = TextEditingController();
  final _estimatedMinutesController = TextEditingController();
  final _ticketExpiryController = TextEditingController();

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
      final dini = (restaurant['diniticketSettings'] ?? restaurant['diniSettings']) as Map<String, dynamic>? ?? {};
      
      setState(() {
        _enabled = dini['enabled'] == true;
        _allowPreOrder = dini['allowPreOrder'] == true;
        _allowRemoteJoin = dini['allowRemoteJoin'] == true;
        _autoExpireTickets = dini['autoExpireTickets'] == true;
        
        _maxQueueSizeController.text = (dini['maximumQueueSize'] ?? 100).toString();
        _estimatedMinutesController.text = (dini['defaultEstimatedMinutesPerParty'] ?? 15).toString();
        _ticketExpiryController.text = (dini['ticketExpiryMinutes'] ?? 15).toString();
      });
    }
  }

  @override
  void dispose() {
    _maxQueueSizeController.dispose();
    _estimatedMinutesController.dispose();
    _ticketExpiryController.dispose();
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
      'maximumQueueSize': int.tryParse(_maxQueueSizeController.text) ?? 100,
      'defaultEstimatedMinutesPerParty': int.tryParse(_estimatedMinutesController.text) ?? 15,
      'allowPreOrder': _allowPreOrder,
      'allowRemoteJoin': _allowRemoteJoin,
      'ticketExpiryMinutes': int.tryParse(_ticketExpiryController.text) ?? 15,
      'autoExpireTickets': _autoExpireTickets,
    };

    final success = await settings.updateDiniTicketSettings(
      token: session.token!,
      restaurantId: currentRestaurant['id'] ?? currentRestaurant['restaurantId'],
      body: body,
    );

    if (!mounted) return;

    if (success) {
      showAppMessage(context, 'DiniTicket settings saved successfully.');
      Navigator.of(context).pop();
    } else {
      showAppMessage(context, 'Failed to save DiniTicket settings: ${settings.error}');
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
                title: 'DiniTicket Operations',
                subtitle: 'Manage your virtual queue and remote join preferences',
                showBack: true,
              ),
              const EmptySpace(24),
              
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: const Text('Enable DiniTicket Queue', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                subtitle: const Text('Allow customers to join a virtual waitlist.', style: TextStyle(fontSize: 10, color: AppColors.body)),
                value: _enabled,
                onChanged: (val) => setState(() => _enabled = val),
              ),
              const Divider(),
              const EmptySpace(12),

              if (_enabled) ...[
                const Text('Queue Settings', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const EmptySpace(12),
                TextFormField(
                  controller: _maxQueueSizeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Maximum Queue Size (parties)',
                    prefixIcon: Icon(Icons.people_outline, size: 16),
                  ),
                  validator: (v) {
                    final val = int.tryParse(v ?? '');
                    if (val == null || val < 1 || val > 1000) return 'Enter a size between 1 and 1000';
                    return null;
                  },
                ),
                const EmptySpace(16),
                TextFormField(
                  controller: _estimatedMinutesController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Estimated Wait per Party (minutes)',
                    prefixIcon: Icon(Icons.timer_outlined, size: 16),
                  ),
                  validator: (v) {
                    final val = int.tryParse(v ?? '');
                    if (val == null || val < 1 || val > 240) return 'Enter minutes between 1 and 240';
                    return null;
                  },
                ),
                const EmptySpace(24),

                const Text('Features', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const EmptySpace(12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.primary,
                  title: const Text('Allow Pre-order', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  subtitle: const Text('Customers can order food while in the queue.', style: TextStyle(fontSize: 10, color: AppColors.body)),
                  value: _allowPreOrder,
                  onChanged: (val) => setState(() => _allowPreOrder = val),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.primary,
                  title: const Text('Allow Remote Join', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  subtitle: const Text('Customers can join the queue before arriving.', style: TextStyle(fontSize: 10, color: AppColors.body)),
                  value: _allowRemoteJoin,
                  onChanged: (val) => setState(() => _allowRemoteJoin = val),
                ),
                const EmptySpace(24),

                const Text('Ticket Expiry', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const EmptySpace(12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.primary,
                  title: const Text('Auto-Expire Unclaimed Tickets', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  value: _autoExpireTickets,
                  onChanged: (val) => setState(() => _autoExpireTickets = val),
                ),
                if (_autoExpireTickets) ...[
                  const EmptySpace(12),
                  TextFormField(
                    controller: _ticketExpiryController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Grace Period (minutes)',
                      prefixIcon: Icon(Icons.alarm_off_outlined, size: 16),
                    ),
                    validator: (v) {
                      final val = int.tryParse(v ?? '');
                      if (val == null || val < 5 || val > 1440) return 'Enter minutes between 5 and 1440';
                      return null;
                    },
                  ),
                ],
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
