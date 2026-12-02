import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app_theme.dart';
import '../../../core/network/api_config.dart';
import '../../../models/app_models.dart';
import '../../../widgets/owner_navigation.dart';
import '../../../widgets/ui_components.dart';
import '../models/diniticket_models.dart';
import '../state/diniticket_provider.dart';
import 'diniticket_widgets.dart';

class DiniTicketOrdersScreen extends StatefulWidget {
  const DiniTicketOrdersScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<DiniTicketOrdersScreen> createState() => _DiniTicketOrdersScreenState();
}

class _DiniTicketOrdersScreenState extends State<DiniTicketOrdersScreen> {
  DiniTicketOrderStatus? selectedStatus;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DiniTicketProvider>();
    final orders = selectedStatus == null
        ? provider.orders
        : provider.orders.where((order) => order.status == selectedStatus).toList();

    return DetailPageScaffold(
      currentIndex: 2,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(
              title: 'DiniTicket Pre-orders',
              subtitle: 'Track customer tokens from booking to collection',
              showBack: true,
            ),
            const EmptySpace(12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: selectedStatus == null,
                    onTap: () => setState(() => selectedStatus = null),
                  ),
                  ...const [
                    DiniTicketOrderStatus.waiting,
                    DiniTicketOrderStatus.preparing,
                    DiniTicketOrderStatus.ready,
                    DiniTicketOrderStatus.collected,
                    DiniTicketOrderStatus.cancelled,
                    DiniTicketOrderStatus.noShow,
                  ].map(
                    (status) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _FilterChip(
                        label: status.label,
                        selected: selectedStatus == status,
                        onTap: () => setState(() => selectedStatus = status),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const EmptySpace(12),
            if (orders.isEmpty)
              const SurfaceCard(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No DiniTicket orders in this stage.'),
                  ),
                ),
              )
            else
              ...orders.map(
                (order) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: DiniTicketOrderCard(
                    order: order,
                    onTap: () => _openOrder(context, order.id),
                    onAction: order.status.isHistory
                        ? null
                        : () async {
                            if (order.status == DiniTicketOrderStatus.called && !order.verified) {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => DiniTicketVerificationScreen(
                                    orderId: order.id,
                                    onRootSelected: widget.onRootSelected,
                                  ),
                                ),
                              );
                              return;
                            }
                            final ok = await provider.advanceOrder(order.id);
                            if (!context.mounted) return;
                            showAppMessage(
                              context,
                              ok
                                  ? '${order.id} updated. Customer notification queued.'
                                  : 'Unable to update this order. Refresh and try again.',
                            );
                          },
                    onCancel: order.status.isHistory
                        ? null
                        : () {
                            provider.cancelOrder(order.id);
                            showAppMessage(context, '${order.id} cancelled.');
                          },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openOrder(BuildContext context, String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiniTicketOrderDetailsScreen(
          orderId: id,
          onRootSelected: widget.onRootSelected,
        ),
      ),
    );
  }
}

class DiniTicketLiveQueueScreen extends StatelessWidget {
  const DiniTicketLiveQueueScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DiniTicketProvider>();
    final next = provider.waitingQueue;
    return DetailPageScaffold(
      currentIndex: 2,
      onRootSelected: onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(
              title: 'Live Queue',
              subtitle: 'Call tokens and keep the counter moving',
              showBack: true,
            ),
            const EmptySpace(12),
            SurfaceCard(
              backgroundColor: const Color(0xFFFFFCF1),
              borderColor: const Color(0xFFF1DC9D),
              child: Column(
                children: [
                  const Text('NOW SERVING', style: TextStyle(fontSize: 9, color: Color(0xFF946C10), fontWeight: FontWeight.w700, letterSpacing: 1.1)),
                  Text(provider.currentToken > 0 ? formatDiniTicketCode(provider.currentToken) : '—', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  PrimaryButton(
                    label: next.isEmpty ? 'No Waiting Token' : 'Call Token ${formatDiniTicketTokenNumber(next.first.tokenNumber)}',
                    icon: Icons.campaign_outlined,
                    onPressed: provider.isLive && next.isNotEmpty
                        ? () async {
                            final token = next.first.tokenNumber;
                            await provider.serveNext();
                            if (context.mounted) showAppMessage(context, 'Token ${formatDiniTicketTokenNumber(token)} called at the counter.');
                          }
                        : null,
                  ),
                ],
              ),
            ),
            const EmptySpace(12),
            Row(
              children: [
                Expanded(child: MetricCard(icon: Icons.groups_outlined, label: 'Waiting', value: '${provider.waitingCount}', color: AppColors.warning)),
                const SizedBox(width: 7),
                Expanded(child: MetricCard(icon: Icons.soup_kitchen_outlined, label: 'Preparing', value: '${provider.preparingCount}', color: AppColors.warning)),
                const SizedBox(width: 7),
                Expanded(child: MetricCard(icon: Icons.notifications_active_outlined, label: 'Ready', value: '${provider.readyCount}', color: AppColors.success)),
              ],
            ),
            const EmptySpace(16),
            const SectionHeader(title: 'Next Tokens'),
            const SizedBox(height: 7),
            if (next.isEmpty)
              const SurfaceCard(child: Center(child: Text('The live queue is clear.')))
            else
              ...next.map(
                (order) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DiniTicketOrderCard(
                    order: order,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => DiniTicketOrderDetailsScreen(
                          orderId: order.id,
                          onRootSelected: onRootSelected,
                        ),
                      ),
                    ),
                    onAction: () async {
                      final ok = await provider.advanceOrder(order.id);
                      if (!context.mounted || ok) return;
                      showAppMessage(context, 'Unable to update this token. Refresh and try again.');
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class DiniTicketMenuScreen extends StatelessWidget {
  const DiniTicketMenuScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DiniTicketProvider>();
    return DetailPageScaffold(
      currentIndex: 2,
      onRootSelected: onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(
              title: 'DiniTicket Menu',
              subtitle: 'Choose which available dishes can be pre-ordered',
              showBack: true,
            ),
            const EmptySpace(12),
            ...List.generate(provider.menu.length, (index) {
              final entry = provider.menu[index];
              final available = entry.item.availability == MenuAvailability.available;
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: SurfaceCard(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: _DiniTicketFoodImage(source: (entry.item.imageUrl?.trim().isNotEmpty ?? false) ? entry.item.imageUrl! : entry.item.asset, width: 54, height: 54),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(entry.item.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                            Text('${entry.item.category}  •  ₹${entry.item.price}', style: const TextStyle(fontSize: 9.5, color: AppColors.body)),
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 8,
                              runSpacing: 3,
                              children: [
                                _TinySwitch(
                                  label: 'Available',
                                  value: available,
                                  onChanged: (value) => provider.toggleMenuAvailability(index, value),
                                ),
                                _TinySwitch(
                                  label: 'DiniTicket',
                                  value: entry.diniTicketEnabled,
                                  onChanged: available
                                      ? (value) => provider.toggleDiniTicketMenu(index, value)
                                      : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class DiniTicketSettingsScreen extends StatefulWidget {
  const DiniTicketSettingsScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<DiniTicketSettingsScreen> createState() => _DiniTicketSettingsScreenState();
}

class _DiniTicketSettingsScreenState extends State<DiniTicketSettingsScreen> {
  bool initialized = false;
  late bool enabled;
  late bool automatic;
  late Set<int> days;
  late TextEditingController preOpen;
  late TextEditingController preClose;
  late TextEditingController serviceStart;
  late TextEditingController serviceEnd;
  late TextEditingController maxPreBooks;
  late TextEditingController maxTokens;
  late TextEditingController prepMinutes;
  bool _foodsLoaded = false;
  bool _saving = false;
  List<DiniTicketSessionFood> _sessionFoods = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    final settings = context.read<DiniTicketProvider>().settings;
    enabled = settings.enabled;
    automatic = settings.automaticAcceptance;
    days = {...settings.availableDays};
    preOpen = TextEditingController(text: settings.preBookOpening);
    preClose = TextEditingController(text: settings.preBookClosing);
    serviceStart = TextEditingController(text: settings.serviceStart);
    serviceEnd = TextEditingController(text: settings.serviceEnd);
    maxPreBooks = TextEditingController(text: '${settings.maxPreBookings}');
    maxTokens = TextEditingController(text: '${settings.maxActiveTokens}');
    prepMinutes = TextEditingController(text: '${settings.averagePreparationMinutes}');
    initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFoods());
  }

  Future<void> _loadFoods() async {
    if (_foodsLoaded || !mounted) return;
    try {
      final foods = await context.read<DiniTicketProvider>().loadSessionMenu();
      if (!mounted) return;
      setState(() {
        _sessionFoods = foods;
        _foodsLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _foodsLoaded = true);
    }
  }

  @override
  void dispose() {
    preOpen.dispose();
    preClose.dispose();
    serviceStart.dispose();
    serviceEnd.dispose();
    maxPreBooks.dispose();
    maxTokens.dispose();
    prepMinutes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DetailPageScaffold(
      currentIndex: 2,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(
              title: 'DiniTicket Settings',
              subtitle: 'Set availability, capacity, and DiniTicket session food',
              showBack: true,
            ),
            const EmptySpace(12),
            SurfaceCard(
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable DiniTicket', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                subtitle: const Text('Allow customer pre-bookings and live tokens', style: TextStyle(fontSize: 10)),
                value: enabled,
                onChanged: (value) => setState(() => enabled = value),
              ),
            ),
            const SectionHeader(title: 'Pre-book Window'),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: _TimeField(label: 'Opening', controller: preOpen)),
                const SizedBox(width: 8),
                Expanded(child: _TimeField(label: 'Closing', controller: preClose)),
              ],
            ),
            const EmptySpace(12),
            const SectionHeader(title: 'Service Hours'),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: _TimeField(label: 'Starts', controller: serviceStart)),
                const SizedBox(width: 8),
                Expanded(child: _TimeField(label: 'Ends', controller: serviceEnd)),
              ],
            ),
            const EmptySpace(12),
            const Text('Available Days', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.body)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: List.generate(7, (index) {
                const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                final day = index + 1;
                return FilterChip(
                  selected: days.contains(day),
                  label: Text(labels[index], style: const TextStyle(fontSize: 9)),
                  showCheckmark: false,
                  selectedColor: const Color(0xFFFFF3C4),
                  side: BorderSide(color: days.contains(day) ? const Color(0xFFD6A727) : AppColors.border),
                  onSelected: (selected) => setState(() {
                    selected ? days.add(day) : days.remove(day);
                  }),
                );
              }),
            ),
            const EmptySpace(12),
            Row(
              children: [
                Expanded(child: LabelField(label: 'Max pre-bookings', controller: maxPreBooks, keyboardType: TextInputType.number)),
                const SizedBox(width: 8),
                Expanded(child: LabelField(label: 'Max active tokens', controller: maxTokens, keyboardType: TextInputType.number)),
              ],
            ),
            const EmptySpace(10),
            LabelField(label: 'Average preparation time (minutes)', controller: prepMinutes, keyboardType: TextInputType.number),
            const EmptySpace(10),
            SurfaceCard(
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(automatic ? 'Automatic acceptance' : 'Manual acceptance', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                subtitle: Text(automatic ? 'Eligible pre-bookings are accepted immediately.' : 'A team member reviews each pre-booking.', style: const TextStyle(fontSize: 10)),
                value: automatic,
                onChanged: (value) => setState(() => automatic = value),
              ),
            ),
            const EmptySpace(14),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('DiniTicket Food Menu', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                            SizedBox(height: 2),
                            Text('Session-only food. When the configured token limit is reached, this menu is archived automatically.', style: TextStyle(fontSize: 10, color: AppColors.body)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _addFood,
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Add Food'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (!_foodsLoaded)
                    const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                  else if (_sessionFoods.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: const Color(0xFFFFFBF0), borderRadius: BorderRadius.circular(12)),
                      child: const Text('No DiniTicket food added. Add food here before starting the next token session.', style: TextStyle(fontSize: 11, color: AppColors.body)),
                    )
                  else
                    ...List.generate(_sessionFoods.length, (index) => _foodTile(index)),
                ],
              ),
            ),
            const EmptySpace(14),
            PrimaryButton(
              label: _saving ? 'Saving…' : 'Save DiniTicket Settings',
              icon: Icons.save_outlined,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _foodTile(int index) {
    final food = _sessionFoods[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 54,
              height: 54,
              color: const Color(0xFFFFF7E6),
              child: food.imageUrl.isEmpty
                  ? const Icon(Icons.restaurant_menu_rounded, color: AppColors.primary)
                  : Image.network(_productionMediaUrl(food.imageUrl), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.restaurant_menu_rounded, color: AppColors.primary)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(food.name, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text('₹${food.price.toStringAsFixed(food.price.truncateToDouble() == food.price ? 0 : 2)}  •  ${food.preparationTimeMinutes} min', style: const TextStyle(fontSize: 10.5, color: AppColors.body)),
              ],
            ),
          ),
          Switch.adaptive(
            value: food.available,
            onChanged: (value) => setState(() {
              _sessionFoods = [..._sessionFoods]..[index] = DiniTicketSessionFood(
                id: food.id,
                name: food.name,
                price: food.price,
                imageUrl: food.imageUrl,
                preparationTimeMinutes: food.preparationTimeMinutes,
                available: value,
              );
            }),
          ),
          IconButton(onPressed: () => _editFood(index), icon: const Icon(Icons.edit_outlined, size: 18)),
          IconButton(
            onPressed: () => setState(() => _sessionFoods = [..._sessionFoods]..removeAt(index)),
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
          ),
        ],
      ),
    );
  }

  Future<void> _addFood() async {
    final food = await _foodDialog();
    if (food == null || !mounted) return;
    setState(() => _sessionFoods = [..._sessionFoods, food]);
  }

  Future<void> _editFood(int index) async {
    if (index < 0 || index >= _sessionFoods.length) return;
    final food = await _foodDialog(existing: _sessionFoods[index]);
    if (food == null || !mounted) return;
    setState(() => _sessionFoods = [..._sessionFoods]..[index] = food);
  }

  Future<DiniTicketSessionFood?> _foodDialog({DiniTicketSessionFood? existing}) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final price = TextEditingController(text: existing == null ? '' : '${existing.price}');
    final prep = TextEditingController(text: existing == null ? prepMinutes.text : '${existing.preparationTimeMinutes}');
    String imageUrl = existing?.imageUrl ?? '';
    bool available = existing?.available ?? true;
    bool uploading = false;
    String? error;

    final result = await showDialog<DiniTicketSessionFood>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Add DiniTicket Food' : 'Edit DiniTicket Food'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(color: const Color(0xFFFFF7E6), borderRadius: BorderRadius.circular(14)),
                    child: imageUrl.isEmpty
                        ? const Icon(Icons.add_a_photo_outlined, color: AppColors.primary, size: 30)
                        : ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.network(_productionMediaUrl(imageUrl), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined))),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: uploading ? null : () async {
                      final picked = await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
                        withData: true,
                      );
                      final file = picked?.files.single;
                      if (file?.bytes == null) return;
                      setLocal(() => uploading = true);
                      try {
                        final url = await this.context.read<DiniTicketProvider>().uploadSessionFoodImage(file!.bytes!, file.name);
                        if (url.isNotEmpty) setLocal(() => imageUrl = url);
                      } catch (e) {
                        setLocal(() => error = 'Unable to upload image.');
                      } finally {
                        setLocal(() => uploading = false);
                      }
                    },
                    icon: uploading ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.photo_camera_outlined, size: 17),
                    label: Text(uploading ? 'Uploading…' : 'Food Photo'),
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: name, decoration: const InputDecoration(labelText: 'Food Name *')),
                  const SizedBox(height: 10),
                  TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Price (₹) *')),
                  const SizedBox(height: 10),
                  TextField(controller: prep, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Preparation Time (minutes)')),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Available'),
                    value: available,
                    onChanged: (value) => setLocal(() => available = value),
                  ),
                  if (error != null) Text(error!, style: const TextStyle(color: Colors.red, fontSize: 11)),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: uploading ? null : () {
                final parsedPrice = double.tryParse(price.text.trim());
                if (name.text.trim().isEmpty || parsedPrice == null || parsedPrice < 0) {
                  setLocal(() => error = 'Enter a valid food name and price.');
                  return;
                }
                Navigator.pop(dialogContext, DiniTicketSessionFood(
                  id: existing?.id ?? '',
                  name: name.text.trim(),
                  price: parsedPrice,
                  imageUrl: imageUrl,
                  preparationTimeMinutes: int.tryParse(prep.text.trim()) ?? 0,
                  available: available,
                ));
              },
              child: const Text('Save Food'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    price.dispose();
    prep.dispose();
    return result;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final provider = context.read<DiniTicketProvider>();
    try {
      provider.updateSettings(
        provider.settings.copyWith(
          enabled: enabled,
          automaticAcceptance: automatic,
          availableDays: days,
          preBookOpening: preOpen.text,
          preBookClosing: preClose.text,
          serviceStart: serviceStart.text,
          serviceEnd: serviceEnd.text,
          maxPreBookings: int.tryParse(maxPreBooks.text) ?? provider.settings.maxPreBookings,
          maxActiveTokens: int.tryParse(maxTokens.text) ?? provider.settings.maxActiveTokens,
          averagePreparationMinutes: int.tryParse(prepMinutes.text) ?? provider.settings.averagePreparationMinutes,
        ),
      );
      final saved = await provider.saveSessionMenu(_sessionFoods);
      if (!mounted) return;
      setState(() => _sessionFoods = saved);
      showAppMessage(context, 'DiniTicket settings and food menu saved.');
    } catch (e) {
      if (mounted) showAppMessage(context, 'Unable to save DiniTicket food menu.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

}

class DiniTicketOrderDetailsScreen extends StatelessWidget {
  const DiniTicketOrderDetailsScreen({
    required this.orderId,
    required this.onRootSelected,
    super.key,
  });

  final String orderId;
  final ValueChanged<int> onRootSelected;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DiniTicketProvider>();
    final order = provider.findOrder(orderId);
    if (order == null) {
      return DetailPageScaffold(
        currentIndex: 2,
        onRootSelected: onRootSelected,
        body: const Center(child: Text('DiniTicket order not found.')),
      );
    }
    final color = queueStatusColor(order.status);
    return DetailPageScaffold(
      currentIndex: 2,
      onRootSelected: onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeader(
              title: 'Token ${formatDiniTicketTokenNumber(order.tokenNumber)}',
              subtitle: '${order.orderNumber.isEmpty ? order.id : 'Order ${order.orderNumber}'}  •  Pre-booked for ${order.preBookTime}',
              showBack: true,
              actions: [
                IconButton(
                  tooltip: 'Call customer',
                  onPressed: order.phone.trim().isEmpty ? null : () async {
                    final uri = Uri(scheme: 'tel', path: order.phone.trim());
                    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
                    if (!opened && context.mounted) {
                      showAppMessage(context, 'Unable to open the phone dialer.');
                    }
                  },
                  icon: const Icon(Icons.call_outlined, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                StatusPill(label: order.status.label, color: color, background: queueStatusBackground(order.status)),
                StatusPill(label: order.customerStatus.label, color: AppColors.info, background: AppColors.infoSoft, icon: Icons.directions_walk_rounded),
                StatusPill(label: order.paymentStatus.label, color: AppColors.success, background: AppColors.successSoft, icon: Icons.payments_outlined),
              ],
            ),
            const EmptySpace(12),
            SurfaceCard(
              child: Row(
                children: [
                  const CircleAvatar(backgroundColor: AppColors.peach, child: Icon(Icons.person_outline_rounded, color: AppColors.primary)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.customerName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        Text(order.phone, style: const TextStyle(fontSize: 10, color: AppColors.body)),
                        Text('Ordered at ${order.orderedAt}', style: const TextStyle(fontSize: 9, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  PopupMenuButton<DiniTicketCustomerStatus>(
                    tooltip: 'Update arrival',
                    onSelected: (value) => provider.setCustomerStatus(order.id, value),
                    itemBuilder: (_) => DiniTicketCustomerStatus.values
                        .map((status) => PopupMenuItem(value: status, child: Text(status.label)))
                        .toList(),
                    icon: const Icon(Icons.directions_walk_outlined, color: AppColors.info),
                  ),
                ],
              ),
            ),
            const EmptySpace(10),
            SurfaceCard(
              backgroundColor: const Color(0xFFFFFBEB),
              borderColor: const Color(0xFFF1DC9D),
              child: Row(
                children: [
                  const AppIconBadge(icon: Icons.timer_outlined, color: Color(0xFFB7791F), size: 34, iconSize: 18),
                  const SizedBox(width: 9),
                  const Expanded(child: Text('Estimated waiting time', style: TextStyle(fontSize: 10, color: AppColors.body))),
                  Text('${order.estimatedWaitMinutes} min', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                ],
              ),
            ),
            const EmptySpace(10),
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 11, 12, 7),
                    child: Align(alignment: Alignment.centerLeft, child: Text('Order Items', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink))),
                  ),
                  ...order.items.map(
                    (item) => Column(
                      children: [
                        const Divider(),
                        ListTile(
                          dense: true,
                          leading: ClipRRect(borderRadius: BorderRadius.circular(7), child: _DiniTicketFoodImage(source: item.asset, width: 42, height: 42)),
                          title: Text(item.name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                          subtitle: Text('${item.quantity} × ₹${item.price}', style: const TextStyle(fontSize: 9)),
                          trailing: Text('₹${item.total}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Expanded(child: Text('Total', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                        Text('₹${order.amount}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const EmptySpace(10),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Handover Verification', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(height: 5),
                  Text(order.verified ? 'Identity verified. This order can be handed over.' : 'Verify the token number before handover.', style: const TextStyle(fontSize: 10, color: AppColors.body)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DiniTicketVerificationScreen(orderId: order.id, onRootSelected: onRootSelected),
                        ),
                      ),
                      icon: Icon(order.verified ? Icons.verified_rounded : Icons.verified_user_outlined, size: 18),
                      label: Text(order.verified ? 'Verified' : 'Verify Order'),
                    ),
                  ),
                ],
              ),
            ),
            if (!order.status.isHistory) ...[
              const EmptySpace(12),
              PrimaryButton(
                label: queueActionLabel(order.status),
                icon: Icons.arrow_forward_rounded,
                onPressed: () async {
                  if (order.status == DiniTicketOrderStatus.called && !order.verified) {
                    showAppMessage(context, 'Verify this order before collection.');
                    return;
                  }
                  final ok = await provider.advanceOrder(order.id);
                  if (!context.mounted) return;
                  showAppMessage(
                    context,
                    ok
                        ? '${order.id} moved to the next stage. Customer notification queued.'
                        : 'Status update failed. The latest server state was reloaded.',
                  );
                },
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final ok = await provider.cancelOrder(order.id);
                        if (!context.mounted) return;
                        showAppMessage(
                          context,
                          ok
                              ? 'Order cancelled successfully.'
                              : 'Unable to cancel this order. The latest server state was reloaded.',
                        );
                      },
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                      child: const Text('Cancel Order'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final ok = await provider.markNoShow(order.id);
                        if (!context.mounted) return;
                        showAppMessage(
                          context,
                          ok
                              ? 'Order marked as no show.'
                              : 'Unable to mark no show yet. The latest server state was reloaded.',
                        );
                      },
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.body),
                      child: const Text('Mark No Show'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class DiniTicketVerificationScreen extends StatefulWidget {
  const DiniTicketVerificationScreen({required this.orderId, required this.onRootSelected, super.key});

  final String orderId;
  final ValueChanged<int> onRootSelected;

  @override
  State<DiniTicketVerificationScreen> createState() => _DiniTicketVerificationScreenState();
}

class _DiniTicketVerificationScreenState extends State<DiniTicketVerificationScreen> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DiniTicketProvider>();
    final order = provider.findOrder(widget.orderId);
    return DetailPageScaffold(
      currentIndex: 2,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(title: 'Verify Handover', subtitle: 'Match token number', showBack: true),
            const EmptySpace(20),
            Center(
              child: AppIconBadge(
                icon: order?.verified == true ? Icons.verified_rounded : Icons.verified_user_outlined,
                color: order?.verified == true ? AppColors.success : const Color(0xFFB7791F),
                size: 74,
                iconSize: 38,
              ),
            ),
            const EmptySpace(14),
            Center(
              child: Text(
                order?.verified == true ? 'Order Verified' : order == null ? 'Token' : 'Token ${formatDiniTicketTokenNumber(order.tokenNumber)}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink),
              ),
            ),
            const EmptySpace(16),
            LabelField(
              label: 'Enter token number',
              controller: controller,
              hint: order == null ? '' : formatDiniTicketTokenNumber(order.tokenNumber),
              keyboardType: TextInputType.number,
            ),
            const EmptySpace(14),
            if (order?.verified != true) ...[
              PrimaryButton(
                label: 'Verify Token',
                icon: Icons.verified_user_outlined,
                onPressed: order == null ? null : () => _verify(provider, order),
              ),
            ] else ...[
              PrimaryButton(
                label: 'Complete Order',
                icon: Icons.task_alt_rounded,
                onPressed: () async {
                  final ok = await provider.completeOrder(order!.id);
                  if (!context.mounted) return;
                  if (ok) {
                    showAppMessage(context, 'DiniTicket order completed successfully.');
                    Navigator.maybePop(context);
                  } else {
                    showAppMessage(context, 'Unable to complete this order. Refresh and try again.');
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _verify(DiniTicketProvider provider, DiniTicketOrder order) async {
    final enteredToken = int.tryParse(
      controller.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (enteredToken != order.tokenNumber) {
      showAppMessage(context, 'Token does not match this order.');
      return;
    }
    final ok = await provider.handover(order.id);
    if (!mounted) return;
    if (ok) {
      showAppMessage(context, 'Token verified. Order handed over successfully.');
      Navigator.maybePop(context);
    } else {
      showAppMessage(context, 'Verification succeeded locally, but backend handover failed. Refresh and try again.');
    }
  }
}

enum _HistoryPeriod { today, yesterday, week, custom }

class DiniTicketHistoryScreen extends StatefulWidget {
  const DiniTicketHistoryScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<DiniTicketHistoryScreen> createState() => _DiniTicketHistoryScreenState();
}

class _DiniTicketHistoryScreenState extends State<DiniTicketHistoryScreen> {
  _HistoryPeriod period = _HistoryPeriod.today;
  DiniTicketOrderStatus? statusFilter;
  DateTimeRange? customRange;

  DateTime? _orderDate(DiniTicketOrder order) {
    if (order.issuedAt.trim().isEmpty) return null;
    return DateTime.tryParse(order.issuedAt)?.toLocal();
  }

  DateTime _dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

  bool _matchesPeriod(DiniTicketOrder order, DateTime now) {
    final raw = _orderDate(order);
    if (raw == null) return false;
    final date = _dateOnly(raw);
    final today = _dateOnly(now);
    switch (period) {
      case _HistoryPeriod.today:
        return date == today;
      case _HistoryPeriod.yesterday:
        return date == today.subtract(const Duration(days: 1));
      case _HistoryPeriod.week:
        final weekStart = today.subtract(Duration(days: today.weekday - DateTime.monday));
        final weekEnd = weekStart.add(const Duration(days: 7));
        return !date.isBefore(weekStart) && date.isBefore(weekEnd);
      case _HistoryPeriod.custom:
        final range = customRange;
        if (range == null) return false;
        final start = _dateOnly(range.start);
        final endExclusive = _dateOnly(range.end).add(const Duration(days: 1));
        return !date.isBefore(start) && date.isBefore(endExclusive);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allHistory = context.watch<DiniTicketProvider>().historyOrders;
    final now = DateTime.now();
    final periodOrders = allHistory.where((order) => _matchesPeriod(order, now)).toList();
    final orders = switch (statusFilter) {
      DiniTicketOrderStatus.completed => periodOrders
          .where((order) => order.status == DiniTicketOrderStatus.completed || order.status == DiniTicketOrderStatus.collected)
          .toList(),
      DiniTicketOrderStatus.cancelled => periodOrders.where((order) => order.status == DiniTicketOrderStatus.cancelled).toList(),
      DiniTicketOrderStatus.noShow => periodOrders.where((order) => order.status == DiniTicketOrderStatus.noShow).toList(),
      _ => periodOrders,
    };
    const labels = ['Today', 'Yesterday', 'This Week', 'Custom'];
    return DetailPageScaffold(
      currentIndex: 2,
      onRootSelected: widget.onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(title: 'DiniTicket History', subtitle: 'Completed, cancelled, and no-show tokens', showBack: true),
            const EmptySpace(12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_HistoryPeriod.values.length, (index) {
                  final value = _HistoryPeriod.values[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _FilterChip(
                      label: labels[index],
                      selected: period == value,
                      onTap: () async {
                        if (value != _HistoryPeriod.custom) {
                          setState(() => period = value);
                          return;
                        }
                        final picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2025),
                          lastDate: DateTime(2030),
                          initialDateRange: customRange,
                        );
                        if (picked != null && mounted) {
                          setState(() {
                            customRange = picked;
                            period = _HistoryPeriod.custom;
                          });
                        }
                      },
                    ),
                  );
                }),
              ),
            ),
            const EmptySpace(12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(label: 'All Statuses', selected: statusFilter == null, onTap: () => setState(() => statusFilter = null)),
                  const SizedBox(width: 6),
                  _FilterChip(label: 'Completed', selected: statusFilter == DiniTicketOrderStatus.completed, onTap: () => setState(() => statusFilter = DiniTicketOrderStatus.completed)),
                  const SizedBox(width: 6),
                  _FilterChip(label: 'Cancelled', selected: statusFilter == DiniTicketOrderStatus.cancelled, onTap: () => setState(() => statusFilter = DiniTicketOrderStatus.cancelled)),
                  const SizedBox(width: 6),
                  _FilterChip(label: 'No Show', selected: statusFilter == DiniTicketOrderStatus.noShow, onTap: () => setState(() => statusFilter = DiniTicketOrderStatus.noShow)),
                ],
              ),
            ),
            const EmptySpace(12),
            Row(
              children: [
                Expanded(child: MetricCard(icon: Icons.task_alt_rounded, label: 'Completed', value: '${periodOrders.where((order) => order.status == DiniTicketOrderStatus.completed || order.status == DiniTicketOrderStatus.collected).length}', color: AppColors.success)),
                const SizedBox(width: 7),
                Expanded(child: MetricCard(icon: Icons.cancel_outlined, label: 'Cancelled', value: '${periodOrders.where((order) => order.status == DiniTicketOrderStatus.cancelled).length}', color: AppColors.danger)),
                const SizedBox(width: 7),
                Expanded(child: MetricCard(icon: Icons.person_off_outlined, label: 'No Show', value: '${periodOrders.where((order) => order.status == DiniTicketOrderStatus.noShow).length}', color: AppColors.body)),
              ],
            ),
            const EmptySpace(12),
            if (orders.isEmpty)
              const SurfaceCard(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Text('No DiniTicket history for this filter.', style: TextStyle(color: AppColors.body)),
                  ),
                ),
              ),
            ...orders.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DiniTicketOrderCard(
                  order: order,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DiniTicketOrderDetailsScreen(orderId: order.id, onRootSelected: widget.onRootSelected),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 9.5)),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: const Color(0xFFFFF3C4),
      side: BorderSide(color: selected ? const Color(0xFFD6A727) : AppColors.border),
    );
  }
}

class _TinySwitch extends StatelessWidget {
  const _TinySwitch({required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(fontSize: 8.5, color: onChanged == null ? AppColors.muted : AppColors.body)),
        SizedBox(
          height: 24,
          child: Transform.scale(
            scale: .65,
            child: Switch.adaptive(value: value, onChanged: onChanged),
          ),
        ),
      ],
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return LabelField(
      label: label,
      controller: controller,
      readOnly: true,
      suffixIcon: IconButton(
        onPressed: () async {
          final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
          if (picked != null && context.mounted) controller.text = picked.format(context);
        },
        icon: const Icon(Icons.schedule_outlined, size: 18),
      ),
    );
  }
}


class _DiniTicketFoodImage extends StatelessWidget {
  const _DiniTicketFoodImage({required this.source, required this.width, required this.height});
  final String source;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final value = source.trim();
    final placeholder = Container(
      width: width,
      height: height,
      color: const Color(0xFFFFF7E6),
      alignment: Alignment.center,
      child: const Icon(Icons.restaurant_menu_rounded, color: AppColors.primary),
    );
    if (value.isEmpty) return placeholder;
    // DiniTicket food images are backend media, not Flutter assets. Older rows
    // may contain only /api/v1/public/media/... while newer rows contain a
    // full backend URL. Resolve both forms as network images.
    final resolved = _productionMediaUrl(value);
    if (resolved.startsWith('http://') || resolved.startsWith('https://')) {
      return Image.network(resolved, width: width, height: height, fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder);
    }
    return Image.asset(resolved, width: width, height: height, fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder);
  }
}

String _productionMediaUrl(String source) {
  final value = source.trim();
  if (value.isEmpty) return value;
  final apiUri = Uri.parse(ApiConfig.baseUrl);
  final origin = '${apiUri.scheme}://${apiUri.host}${apiUri.hasPort ? ':${apiUri.port}' : ''}';
  final apiPath = value.indexOf('/api/v1/');
  if (apiPath >= 0) return '$origin${value.substring(apiPath)}';
  if (value.startsWith('/api/')) return '$origin$value';
  if (value.startsWith('api/')) return '$origin/$value';
  if (value.startsWith('/public/')) return '${ApiConfig.baseUrl}$value';
  return value;
}
