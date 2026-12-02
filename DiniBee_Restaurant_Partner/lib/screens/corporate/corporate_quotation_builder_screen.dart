import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../features/corporate/models/corporate_booking_models.dart';
import '../../features/corporate/state/corporate_negotiation_provider.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../models/app_models.dart';

class CorporateQuotationBuilderScreen extends StatefulWidget {
  const CorporateQuotationBuilderScreen({required this.booking, super.key});

  final CorporateBookingModel booking;

  @override
  State<CorporateQuotationBuilderScreen> createState() => _CorporateQuotationBuilderScreenState();
}

class _QuotationBuilderItem {
  _QuotationBuilderItem({
    this.menuItemId,
    required this.itemName,
    this.category,
    this.quantity = 1,
    required this.unitPrice,
    this.notes,
  });

  String? menuItemId;
  String itemName;
  String? category;
  int quantity;
  double unitPrice;
  String? notes;

  double get totalPrice => quantity * unitPrice;
}

class _CorporateQuotationBuilderScreenState extends State<CorporateQuotationBuilderScreen> {
  final _formKey = GlobalKey<FormState>();
  final List<_QuotationBuilderItem> _items = [];

  final TextEditingController _taxPercentController = TextEditingController(text: '5.0');
  final TextEditingController _additionalChargesController = TextEditingController(text: '0');
  final TextEditingController _additionalChargesNotesController = TextEditingController();
  final TextEditingController _discountController = TextEditingController(text: '0');
  final TextEditingController _termsController = TextEditingController(
    text: '1. Full payment is required to confirm booking.\n2. Cancellation with full refund permitted up to 48 hours prior.\n3. Final headcount can be updated up to 24 hours prior.',
  );

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    // Pre-populate if previous quotation exists
    final prev = widget.booking.currentQuotation;
    if (prev != null) {
      for (final it in prev.items) {
        _items.add(_QuotationBuilderItem(
          menuItemId: it.menuItemId,
          itemName: it.itemName,
          category: it.category,
          quantity: it.quantity,
          unitPrice: it.unitPrice,
          notes: it.notes,
        ));
      }
      _taxPercentController.text = prev.taxPercent.toString();
      _additionalChargesController.text = prev.additionalCharges.toString();
      _additionalChargesNotesController.text = prev.additionalChargesNotes ?? '';
      _discountController.text = prev.discountAmount.toString();
      if (prev.termsAndConditions != null) {
        _termsController.text = prev.termsAndConditions!;
      }
    }

    _recalculateTotals();
  }

  @override
  void dispose() {
    _taxPercentController.dispose();
    _additionalChargesController.dispose();
    _additionalChargesNotesController.dispose();
    _discountController.dispose();
    _termsController.dispose();
    super.dispose();
  }

  double get _subtotal {
    if (_items.isEmpty) return 0.0;
    return _items.fold(0.0, (acc, it) => acc + it.totalPrice);
  }

  double get _taxPercent => double.tryParse(_taxPercentController.text) ?? 5.0;
  double get _taxAmount => (_subtotal * _taxPercent) / 100.0;
  double get _additionalCharges => double.tryParse(_additionalChargesController.text) ?? 0.0;
  double get _discount => double.tryParse(_discountController.text) ?? 0.0;

  double get _grandTotal {
    final t = _subtotal + _taxAmount + _additionalCharges - _discount;
    return t < 0 ? 0.0 : t;
  }

  double get _perPersonRate => widget.booking.guestCount > 0 ? _subtotal / widget.booking.guestCount : 0.0;

  void _recalculateTotals() {
    setState(() {});
  }

  void _addItemDialog(BuildContext context) {
    final operations = context.read<RestaurantOperationsProvider>();
    final menuItems = operations.menuItems;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return _AddItemSheet(
          availableMenuItems: menuItems,
          onItemsAdded: (items) {
            setState(() {
              _items.addAll(items);
              _recalculateTotals();
            });
          },
        );
      },
    );
  }

  Future<void> _submitQuotation() async {
    if (!_formKey.currentState!.validate()) return;

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one menu item or service line to the quotation.')),
      );
      return;
    }

    final advance = _grandTotal;
    if (advance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add items to calculate quotation amount.')),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      final prov = context.read<CorporateNegotiationProvider>();
      final body = {
        'bookingRequestId': widget.booking.id,
        'perPersonPrice': _perPersonRate,
        'subtotal': _subtotal,
        'taxPercent': _taxPercent,
        'taxAmount': _taxAmount,
        'additionalCharges': _additionalCharges,
        'additionalChargesNotes': _additionalChargesNotesController.text.trim(),
        'discountAmount': _discount,
        'totalAmount': _grandTotal,
        'advanceAmount': advance,
        'termsAndConditions': _termsController.text.trim(),
        'items': _items.map((it) => {
              'menuItemId': it.menuItemId,
              'itemName': it.itemName,
              'category': it.category,
              'quantity': it.quantity,
              'unitPrice': it.unitPrice,
              'totalPrice': it.totalPrice,
              'notes': it.notes,
            }).toList(),
      };

      await prov.sendQuotation(body);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quotation sent to customer successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send quotation: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final b = widget.booking;
    final nextVersion = (b.currentQuotation?.versionNumber ?? 0) + 1;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkCanvas : const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: Text(
          b.currentQuotation != null ? 'Revise Quotation (v$nextVersion)' : 'Create Quotation (v1)',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Top Request Summary Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.companyName,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${b.eventType} · ${b.eventDate} at ${b.startTime} · ${b.guestCount} guests',
                    style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.black54),
                  ),
                  if (b.estimatedBudget > 0)
                    Text(
                      'Customer Budget: ₹${b.estimatedBudget.toInt()}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                    ),
                ],
              ),
            ),

            // If Customer requested changes, display notes banner
            if (b.changeRequestNotes != null && b.changeRequestNotes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFEDD5)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.edit_note_rounded, color: Color(0xFFC2410C), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Customer Change Request:',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFF9A3412)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            b.changeRequestNotes!,
                            style: const TextStyle(fontSize: 12, color: Color(0xFF7C2D12)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Section: Menu Items & Packages
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Menu Items & Services', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                TextButton.icon(
                  onPressed: () => _addItemDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Item'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_items.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.restaurant_menu_rounded, size: 36, color: isDark ? Colors.white24 : Colors.black26),
                      const SizedBox(height: 8),
                      const Text('No items added to quotation', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(
                        'Select items from your menu or add custom packages.',
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.black54),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _addItemDialog(context),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Add Menu Item'),
                      ),
                    ],
                  ),
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final it = _items[i];
                    return ListTile(
                      dense: true,
                      title: Text(it.itemName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: Text(
                        '${it.quantity} × ₹${it.unitPrice.toInt()}${it.category != null ? ' · ${it.category}' : ''}',
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.black54),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '₹${it.totalPrice.toInt()}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
                            onPressed: () {
                              setState(() {
                                _items.removeAt(i);
                                _recalculateTotals();
                              });
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 20),

            // Section: Pricing Breakdown & Additional Charges
            const Text('Pricing & Charges', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Items Subtotal:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      Text('₹${_subtotal.toInt()}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Per Guest Rate (${b.guestCount} guests):',
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.black54),
                      ),
                      Text('₹${_perPersonRate.toInt()}/guest', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const Divider(height: 20),

                  // Tax %
                  Row(
                    children: [
                      const Expanded(
                        flex: 2,
                        child: Text('Taxes (%):', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                      Expanded(
                        flex: 1,
                        child: TextFormField(
                          controller: _taxPercentController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(isDense: true, suffixText: '%'),
                          onChanged: (_) => _recalculateTotals(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('₹${_taxAmount.toInt()}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Additional charges
                  Row(
                    children: [
                      const Expanded(
                        flex: 2,
                        child: Text('Extra Charges (Hall/Setup):', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                      Expanded(
                        flex: 1,
                        child: TextFormField(
                          controller: _additionalChargesController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(isDense: true, prefixText: '₹'),
                          onChanged: (_) => _recalculateTotals(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _additionalChargesNotesController,
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: 'Note for extra charges (e.g. Private Hall decoration)',
                      hintStyle: TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Discount
                  Row(
                    children: [
                      const Expanded(
                        flex: 2,
                        child: Text('Discount:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                      Expanded(
                        flex: 1,
                        child: TextFormField(
                          controller: _discountController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(isDense: true, prefixText: '₹'),
                          onChanged: (_) => _recalculateTotals(),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  // Grand Total
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Quotation Amount:', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                      Text(
                        '₹${_grandTotal.toInt()}',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppColors.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Terms and conditions
            const Text('Terms & Conditions', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _termsController,
              maxLines: 4,
              decoration: InputDecoration(
                filled: true,
                fillColor: isDark ? AppColors.darkSurface : Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),

            const SizedBox(height: 28),

            // Send Button
            ElevatedButton(
              onPressed: _submitting ? null : _submitQuotation,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _submitting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(
                      b.currentQuotation != null ? 'Send Revised Quotation (v$nextVersion)' : 'Send Quotation to Customer',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _AddItemSheet extends StatefulWidget {
  const _AddItemSheet({required this.availableMenuItems, required this.onItemsAdded});

  final List<MenuItemModel> availableMenuItems;
  final ValueChanged<List<_QuotationBuilderItem>> onItemsAdded;

  @override
  State<_AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<_AddItemSheet> {
  final TextEditingController _customNameController = TextEditingController();
  final TextEditingController _customCategoryController = TextEditingController();
  final TextEditingController _customPriceController = TextEditingController();
  final TextEditingController _customQuantityController = TextEditingController(text: '1');
  final TextEditingController _searchController = TextEditingController();

  final Map<String, int> _selectedQuantities = {};
  final Map<String, MenuItemModel> _selectedItems = {};
  bool _isCustom = false;

  @override
  void dispose() {
    _customNameController.dispose();
    _customCategoryController.dispose();
    _customPriceController.dispose();
    _customQuantityController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _toggleItem(MenuItemModel m) {
    setState(() {
      final key = m.id ?? m.name;
      if (_selectedItems.containsKey(key)) {
        _selectedItems.remove(key);
        _selectedQuantities.remove(key);
      } else {
        _selectedItems[key] = m;
        _selectedQuantities[key] = 1;
      }
    });
  }

  void _incrementQty(MenuItemModel m) {
    setState(() {
      final key = m.id ?? m.name;
      _selectedItems[key] = m;
      _selectedQuantities[key] = (_selectedQuantities[key] ?? 0) + 1;
    });
  }

  void _decrementQty(MenuItemModel m) {
    setState(() {
      final key = m.id ?? m.name;
      final current = _selectedQuantities[key] ?? 0;
      if (current <= 1) {
        _selectedItems.remove(key);
        _selectedQuantities.remove(key);
      } else {
        _selectedQuantities[key] = current - 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.toLowerCase();
    final filtered = widget.availableMenuItems.where((m) => m.name.toLowerCase().contains(query)).toList();

    double totalSelectedAmount = 0;
    for (final entry in _selectedQuantities.entries) {
      final item = _selectedItems[entry.key];
      if (item != null) {
        totalSelectedAmount += item.price * entry.value;
      }
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 20,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text('Add Line Items', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      if (!_isCustom && _selectedItems.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_selectedItems.length} selected',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                        ),
                      ],
                    ],
                  ),
                  TextButton(
                    onPressed: () => setState(() => _isCustom = !_isCustom),
                    child: Text(_isCustom ? 'Pick From Menu' : 'Custom Package/Item'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (!_isCustom) ...[
                TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: 'Search menu item...',
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 240,
                  child: filtered.isEmpty
                      ? const Center(child: Text('No matching menu items'))
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final m = filtered[i];
                            final key = m.id ?? m.name;
                            final isSel = _selectedItems.containsKey(key);
                            final qty = _selectedQuantities[key] ?? 1;

                            return InkWell(
                              onTap: () => _toggleItem(m),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                child: Row(
                                  children: [
                                    Checkbox(
                                      value: isSel,
                                      activeColor: AppColors.primary,
                                      onChanged: (_) => _toggleItem(m),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            m.name,
                                            style: TextStyle(
                                              fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                          ),
                                          Text(
                                            '${m.category} · ₹${m.price.toInt()}',
                                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isSel)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          InkWell(
                                            onTap: () => _decrementQty(m),
                                            borderRadius: BorderRadius.circular(16),
                                            child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                border: Border.all(color: Colors.grey.shade400),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(Icons.remove, size: 14),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 8),
                                            child: Text(
                                              '$qty',
                                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () => _incrementQty(m),
                                            borderRadius: BorderRadius.circular(16),
                                            child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: const BoxDecoration(
                                                color: AppColors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(Icons.add, size: 14, color: Colors.white),
                                            ),
                                          ),
                                        ],
                                      )
                                    else
                                      IconButton(
                                        icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
                                        onPressed: () => _toggleItem(m),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_selectedItems.isNotEmpty)
                      Text(
                        'Total: ₹${totalSelectedAmount.toInt()}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      )
                    else
                      const Text(
                        'Tap items to select multiple',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ElevatedButton(
                      onPressed: _selectedItems.isEmpty
                          ? null
                          : () {
                              final itemsToAdd = <_QuotationBuilderItem>[];
                              for (final entry in _selectedQuantities.entries) {
                                final m = _selectedItems[entry.key];
                                if (m != null) {
                                  itemsToAdd.add(_QuotationBuilderItem(
                                    menuItemId: m.id,
                                    itemName: m.name,
                                    category: m.category,
                                    quantity: entry.value,
                                    unitPrice: m.price.toDouble(),
                                  ));
                                }
                              }
                              widget.onItemsAdded(itemsToAdd);
                              Navigator.pop(context);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                      child: Text(
                        _selectedItems.isEmpty
                            ? 'Select Items'
                            : 'Add ${_selectedItems.length} Item${_selectedItems.length > 1 ? 's' : ''} to Quote',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                TextField(
                  controller: _customNameController,
                  decoration: const InputDecoration(labelText: 'Item or Package Name', isDense: true),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _customCategoryController,
                  decoration: const InputDecoration(labelText: 'Category (e.g. Buffet, Starter, Dessert)', isDense: true),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _customPriceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Unit Price', prefixText: '₹', isDense: true),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _customQuantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity', isDense: true),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final name = _customNameController.text.trim();
                      final price = double.tryParse(_customPriceController.text) ?? 0.0;
                      final qty = int.tryParse(_customQuantityController.text) ?? 1;
                      if (name.isEmpty || price <= 0 || qty <= 0) return;
                      widget.onItemsAdded([
                        _QuotationBuilderItem(
                          itemName: name,
                          category: _customCategoryController.text.trim(),
                          quantity: qty,
                          unitPrice: price,
                        ),
                      ]);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Add Custom Item to Quote', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
