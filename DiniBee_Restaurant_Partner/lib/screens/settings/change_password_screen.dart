import 'package:flutter/material.dart';
import 'package:provider/provider.dart';


import '../../features/session/state/owner_session_provider.dart';
import '../../widgets/ui_components.dart';
import '../../widgets/owner_navigation.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isLoading = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    final session = context.read<OwnerSessionProvider>();
    final success = await session.changePassword(
      currentPassword: _currentController.text,
      newPassword: _newController.text,
    );
    
    if (!mounted) return;
    
    setState(() => _isLoading = false);
    
    if (success) {
      showAppMessage(context, 'Password changed successfully. Please sign in again.');
      // The session provider will automatically logout and the root router will jump to login.
    } else {
      showAppMessage(context, 'Failed to change password: ${session.lastError}');
    }
  }

  @override
  Widget build(BuildContext context) {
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
                title: 'Change Password',
                subtitle: 'Update your account password',
                showBack: true,
              ),
              const EmptySpace(24),
              TextFormField(
                controller: _currentController,
                obscureText: _obscureCurrent,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  labelText: 'Current Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureCurrent ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
                    onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Current password is required';
                  return null;
                },
              ),
              const EmptySpace(16),
              TextFormField(
                controller: _newController,
                obscureText: _obscureNew,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  labelText: 'New Password',
                  prefixIcon: const Icon(Icons.key_outlined, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
                    onPressed: () => setState(() => _obscureNew = !_obscureNew),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.length < 8) return 'Password must be at least 8 characters';
                  if (!v.contains(RegExp(r'[A-Z]'))) return 'Must contain uppercase letter';
                  if (!v.contains(RegExp(r'[a-z]'))) return 'Must contain lowercase letter';
                  if (!v.contains(RegExp(r'[0-9]'))) return 'Must contain a number';
                  return null;
                },
              ),
              const EmptySpace(16),
              TextFormField(
                controller: _confirmController,
                obscureText: _obscureConfirm,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  labelText: 'Confirm New Password',
                  prefixIcon: const Icon(Icons.key_outlined, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
                    onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
                validator: (v) {
                  if (v != _newController.text) return 'Passwords do not match';
                  return null;
                },
              ),
              const EmptySpace(32),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Change Password'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
