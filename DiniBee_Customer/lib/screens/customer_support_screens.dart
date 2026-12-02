import 'dart:async';
import 'package:flutter/material.dart';

import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../data/repositories/support_repository.dart';

class SupportTicketModel {
  SupportTicketModel({required this.ticketId, required this.category, required this.subject, required this.description, required this.status, required this.version});
  final String ticketId; final String category; final String subject; final String description; String status; int version;
}

class SupportTicketBridge extends ChangeNotifier {
  static final SupportTicketBridge instance = SupportTicketBridge._internal();
  SupportTicketBridge._internal();
  SupportTicketModel? _activeTicket;
  String selectedCategory = 'Food Order Issue';
  SupportTicketModel? get activeTicket => _activeTicket;
  void selectCategory(String value) { selectedCategory = value; notifyListeners(); }
  void setTicket(SupportTicketModel? value) { _activeTicket = value; notifyListeners(); }
}

// -------------------------------------------------------------
// STEPPER HEADER: (1) Category -> (2) Chat -> (3) Resolved
// -------------------------------------------------------------
class SupportStepperHeader extends StatelessWidget {
  const SupportStepperHeader({super.key, required this.currentStep});

  final int currentStep; // 1, 2, 3

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E2127) : Colors.white,
        border: Border(bottom: BorderSide(color: dark ? Colors.white12 : Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: <Widget>[
          _buildStepItem(context, 1, 'Category'),
          _buildLine(1),
          _buildStepItem(context, 2, 'Chat'),
          _buildLine(2),
          _buildStepItem(context, 3, 'Resolved'),
        ],
      ),
    );
  }

  Widget _buildStepItem(BuildContext context, int step, String label) {
    final isActive = currentStep == step;
    final isDone = currentStep > step;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: <Widget>[
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive
                ? AppColors.gold
                : isDone
                    ? const Color(0xFF2E7D32)
                    : (dark ? Colors.white24 : Colors.grey.shade300),
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                : Text(
                    '$step',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: isActive ? const Color(0xFF201700) : (dark ? Colors.white70 : Colors.grey.shade700),
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
            color: isActive ? (dark ? Colors.white : const Color(0xFF10131A)) : (dark ? Colors.white54 : Colors.grey.shade600),
          ),
        ),
      ],
    );
  }

  Widget _buildLine(int step) {
    final isDone = currentStep > step;
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        color: isDone ? const Color(0xFF2E7D32) : Colors.grey.shade300,
      ),
    );
  }
}

// -------------------------------------------------------------
// STEP 1: SELECT ISSUE CATEGORY SCREEN
// -------------------------------------------------------------
class RaiseIssueCategoryScreen extends StatefulWidget {
  const RaiseIssueCategoryScreen({super.key});

  @override
  State<RaiseIssueCategoryScreen> createState() => _RaiseIssueCategoryScreenState();
}

class _RaiseIssueCategoryScreenState extends State<RaiseIssueCategoryScreen> {
  String _selectedCategory = 'Food Order Issue';

  final List<Map<String, dynamic>> _categories = [
    {'title': 'Reservation / Booking Issue', 'icon': Icons.calendar_today_rounded},
    {'title': 'Table Management Issue', 'icon': Icons.table_restaurant_rounded},
    {'title': 'Food Order Issue', 'icon': Icons.fastfood_rounded},
    {'title': 'Takeaway Order Issue', 'icon': Icons.shopping_bag_rounded},
    {'title': 'DiniTicket / Queue Issue', 'icon': Icons.confirmation_number_rounded},
    {'title': 'Payment / Payout Issue', 'icon': Icons.account_balance_wallet_rounded},
    {'title': 'App Technical Issue', 'icon': Icons.phone_android_rounded},
    {'title': 'Menu / Item Issue', 'icon': Icons.restaurant_menu_rounded},
    {'title': 'Profile / Business Issue', 'icon': Icons.business_center_rounded},
    {'title': 'Other', 'icon': Icons.more_horiz_rounded},
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFFCFCFD),
      appBar: AppBar(
        title: const Text('Raise an Issue', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: <Widget>[
          const SupportStepperHeader(currentStep: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Text(
                  'Select Issue Category',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: dark ? Colors.white : const Color(0xFF10131A),
                  ),
                ),
                const SizedBox(height: 12),
                ..._categories.map((cat) {
                  final title = cat['title'] as String;
                  final icon = cat['icon'] as IconData;
                  final isSelected = title == _selectedCategory;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: isSelected
                          ? (dark ? const Color(0xFF2C2412) : const Color(0xFFFFFBF0))
                          : (dark ? const Color(0xFF1E2127) : Colors.white),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: () {
                          setState(() => _selectedCategory = title);
                          SupportTicketBridge.instance.selectCategory(title);
                          Navigator.pushNamed(
                            context,
                            AppRoutes.connectingToSupport,
                            arguments: {'category': title},
                          );
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.gold
                                  : (dark ? Colors.white12 : const Color(0xFFE0E0E8)),
                              width: isSelected ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.gold.withValues(alpha: 0.2)
                                      : (dark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF4F4F8)),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  icon,
                                  size: 18,
                                  color: isSelected ? AppColors.goldDeep : (dark ? Colors.white70 : Colors.black87),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  title,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                    color: isSelected
                                        ? (dark ? AppColors.gold : AppColors.goldDeep)
                                        : (dark ? Colors.white : const Color(0xFF10131A)),
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: isSelected ? AppColors.goldDeep : Colors.grey,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------
// STEP 2: CONNECTING TO SUPPORT SCREEN
// -------------------------------------------------------------
class ConnectingToSupportScreen extends StatefulWidget {
  const ConnectingToSupportScreen({super.key});

  @override
  State<ConnectingToSupportScreen> createState() => _ConnectingToSupportScreenState();
}

class _ConnectingToSupportScreenState extends State<ConnectingToSupportScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRoutes.supportLiveChat);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFFCFCFD),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              const SizedBox(height: 10),
              Column(
                children: <Widget>[
                  // Center Agent Illustration Badge
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.gold.withValues(alpha: 0.12),
                        ),
                      ),
                      Container(
                        width: 100,
                        height: 100,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.gold,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.headset_mic_rounded,
                            size: 54,
                            color: Color(0xFF1E1500),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  const Text(
                    'Connecting to Support',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.goldDeep,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Please wait while we connect you\nto our support team...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: dark ? Colors.white70 : const Color(0xFF5A5C60),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Animated Loading Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (index) {
                      return Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: const BoxDecoration(
                          color: AppColors.goldDeep,
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                  ),
                ],
              ),

              // Bottom Tip Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2127) : const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: dark ? Colors.white12 : const Color(0xFFFFF0C2)),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.lightbulb_outline_rounded, color: AppColors.goldDeep, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Did you know?',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.goldDeep),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'You can share photos, and order details in the chat for faster resolution.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: dark ? Colors.white70 : const Color(0xFF5A5C60),
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------
// STEPS 3, 4, 5: LIVE CHAT STREAM SCREEN
// -------------------------------------------------------------
class SupportLiveChatScreen extends StatefulWidget {
  const SupportLiveChatScreen({super.key});

  @override
  State<SupportLiveChatScreen> createState() => _SupportLiveChatScreenState();
}

class _SupportLiveChatScreenState extends State<SupportLiveChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SupportRepository _repo = SupportRepository();
  final List<Map<String, dynamic>> _messages = [];
  Timer? _refreshTimer;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadConversation();
    // Keep admin/support replies visible while the customer leaves chat open.
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) _loadConversation();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadConversation() async {
    try {
      var ticket = SupportTicketBridge.instance.activeTicket;
      if (ticket == null) {
        final latest = await _repo.listTickets();
        final open = latest.where((e) => !{'CLOSED','RESOLVED'}.contains(('${e['status'] ?? ''}').toUpperCase())).toList();
        final raw = open.isNotEmpty ? open.first : await _repo.createTicket(
          category: SupportTicketBridge.instance.selectedCategory,
          subject: SupportTicketBridge.instance.selectedCategory,
          description: 'Customer requested support from the DiniBee app.',
        );
        ticket = _ticket(raw);
        SupportTicketBridge.instance.setTicket(ticket);
      }
      final rows = await _repo.listMessages(ticket.ticketId);
      if (!mounted) return;
      setState(() {
        _messages..clear()..addAll(rows.map((m) => {
          'isUser': m['fromSupport'] != true,
          'text': '${m['message'] ?? ''}',
          'time': _formatTime(m['createdAt']),
        }));
        _loading = false; _error = null;
      });
    } catch (e) { if (mounted) setState(() { _loading=false; _error='Unable to load support conversation.'; }); }
  }

  SupportTicketModel _ticket(Map<String,dynamic> m) => SupportTicketModel(
    ticketId: '${m['id'] ?? ''}', category: '${m['category'] ?? SupportTicketBridge.instance.selectedCategory}',
    subject: '${m['subject'] ?? ''}', description: '${m['description'] ?? ''}', status: '${m['status'] ?? 'OPEN'}',
    version: m['version'] is num ? (m['version'] as num).toInt() : int.tryParse('${m['version']}') ?? 0);

  String _formatTime(dynamic raw) { final d=DateTime.tryParse('${raw ?? ''}')?.toLocal(); if(d==null)return ''; final h=d.hour%12==0?12:d.hour%12; return '$h:${d.minute.toString().padLeft(2,'0')} ${d.hour>=12?'PM':'AM'}'; }

  Future<void> _sendMessage() async {
    final text = _msgController.text.trim(); final ticket=SupportTicketBridge.instance.activeTicket;
    if (text.isEmpty || ticket == null) return;
    try { await _repo.sendMessage(ticket.ticketId, text); _msgController.clear(); await _loadConversation();
      if (_scrollController.hasClients) _scrollController.animateTo(_scrollController.position.maxScrollExtent,duration:const Duration(milliseconds:250),curve:Curves.easeOut);
    } catch (_) { if(mounted) showBookEatMessage(context,'Message could not be sent. Please try again.'); }
  }

  void _attachImage() { showBookEatMessage(context, 'Attachment upload is not available on the current support API.'); }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFF7F7FA),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.gold,
              ),
              child: const Center(
                child: Text('🐝', style: TextStyle(fontSize: 18)),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'DiniBee Support',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                Row(
                  children: const <Widget>[
                    CircleAvatar(radius: 3, backgroundColor: Color(0xFF2E7D32)),
                    SizedBox(width: 4),
                    Text(
                      'Online',
                      style: TextStyle(fontSize: 11, color: Color(0xFF2E7D32), fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.supportChatClosed),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.gold.withValues(alpha: 0.15),
                foregroundColor: AppColors.goldDeep,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              child: const Text('End Chat', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // Order Details Banner
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2127) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dark ? Colors.white12 : const Color(0xFFE8E8EE)),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.fastfood_rounded, color: AppColors.goldDeep, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(SupportTicketBridge.instance.activeTicket?.category ?? SupportTicketBridge.instance.selectedCategory, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                      Text(
                        SupportTicketBridge.instance.activeTicket == null ? 'Support request' : 'Ticket ${SupportTicketBridge.instance.activeTicket!.ticketId}',
                        style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => showBookEatMessage(context, 'Support ticket details'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('View Details', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),

          // Messages Stream
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final item = _messages[index];
                final isUser = item['isUser'] as bool;
                final text = item['text'] as String;
                final time = item['time'] as String;
                final image = item['image'] as String?;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (!isUser) ...[
                        Container(
                          width: 28,
                          height: 28,
                          margin: const EdgeInsets.only(right: 8, top: 4),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.gold,
                          ),
                          child: const Center(child: Text('🐝', style: TextStyle(fontSize: 14))),
                        ),
                      ],
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isUser
                                ? AppColors.gold
                                : (dark ? const Color(0xFF1E2127) : Colors.white),
                            borderRadius: BorderRadius.circular(16).copyWith(
                              bottomRight: isUser ? const Radius.circular(2) : null,
                              topLeft: !isUser ? const Radius.circular(2) : null,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: <Widget>[
                              if (image != null) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.asset(
                                    image,
                                    width: 180,
                                    height: 120,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 180,
                                      height: 120,
                                      color: Colors.amber.shade100,
                                      child: const Icon(Icons.fastfood, color: AppColors.goldDeep),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                              ],
                              if (text.isNotEmpty)
                                Text(
                                  text,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    fontWeight: isUser ? FontWeight.w600 : FontWeight.w400,
                                    color: isUser
                                        ? const Color(0xFF201700)
                                        : (dark ? Colors.white : const Color(0xFF10131A)),
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    time,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: isUser
                                          ? const Color(0xFF664F00)
                                          : (dark ? Colors.white38 : Colors.black45),
                                    ),
                                  ),
                                  if (isUser) ...[
                                    const SizedBox(width: 4),
                                    const Icon(Icons.done_all_rounded, size: 12, color: Color(0xFF2E7D32)),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Green Issue Resolved Banner
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFA5D6A7)),
            ),
            child: Row(
              children: <Widget>[
                const Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32), size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        SupportTicketBridge.instance.activeTicket?.status == 'RESOLVED' ? 'Issue Resolved' : 'Support ticket open',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1B5E20)),
                      ),
                      Text(
                        SupportTicketBridge.instance.activeTicket?.status == 'RESOLVED' ? 'This ticket has been resolved by support.' : 'Waiting for admin/support reply.',
                        style: const TextStyle(fontSize: 10.5, color: Color(0xFF2E7D32)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Input Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2127) : Colors.white,
              border: Border(top: BorderSide(color: dark ? Colors.white12 : const Color(0xFFE0E0E8))),
            ),
            child: SafeArea(
              child: Row(
                children: <Widget>[
                  IconButton(
                    icon: const Icon(Icons.attach_file_rounded, color: Colors.grey),
                    onPressed: _attachImage,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      style: TextStyle(fontSize: 13, color: dark ? Colors.white : Colors.black),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(fontSize: 13, color: dark ? Colors.white38 : Colors.grey),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        filled: true,
                        fillColor: dark ? const Color(0xFF2A2D35) : const Color(0xFFF4F4F8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _sendMessage,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.gold,
                      ),
                      child: const Center(
                        child: Icon(Icons.send_rounded, color: Color(0xFF1E1500), size: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------
// STEP 6: CHAT CLOSED (SUCCESS SCREEN)
// -------------------------------------------------------------
class ChatClosedScreen extends StatelessWidget {
  const ChatClosedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFFCFCFD),
      appBar: AppBar(
        title: const Text('Chat Closed', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Column(
                children: <Widget>[
                  const SizedBox(height: 20),
                  // Green Checkmark with Confetti
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFE8F5E9),
                        ),
                      ),
                      Container(
                        width: 76,
                        height: 76,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF2E7D32),
                        ),
                        child: const Center(
                          child: Icon(Icons.check_rounded, color: Colors.white, size: 44),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  Text(
                    SupportTicketBridge.instance.activeTicket?.status == 'RESOLVED' ? 'Issue Resolved' : 'Support Chat Closed',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF10131A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    SupportTicketBridge.instance.activeTicket?.status == 'RESOLVED' ? 'Your issue has been resolved by support.' : 'You can return to support to continue this ticket.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: dark ? Colors.white70 : const Color(0xFF5A5C60),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Ticket Details Card
                  SurfaceCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: <Widget>[
                        _TicketSummaryRow(label: 'Ticket', value: SupportTicketBridge.instance.activeTicket?.ticketId ?? '-', isBold: true),
                        const Divider(height: 16),
                        _TicketSummaryRow(label: 'Category', value: SupportTicketBridge.instance.activeTicket?.category ?? SupportTicketBridge.instance.selectedCategory),
                        const Divider(height: 16),
                        _TicketSummaryRow(label: 'Status', value: SupportTicketBridge.instance.activeTicket?.status ?? 'OPEN'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text(
                    'If you face any further issues,\nyou can start a new chat anytime.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: dark ? Colors.white60 : Colors.black54,
                      height: 1.4,
                    ),
                  ),
                ],
              ),

              // Action Buttons
              Column(
                children: <Widget>[
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pushNamedAndRemoveUntil(
                        context,
                        AppRoutes.bookingCompleted,
                        (_) => false,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: const Color(0xFF1E1500),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Back to Order', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pushNamedAndRemoveUntil(
                        context,
                        AppRoutes.myBookings,
                        (_) => false,
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.goldDeep),
                        foregroundColor: AppColors.goldDeep,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('View My Bookings', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketSummaryRow extends StatelessWidget {
  const _TicketSummaryRow({required this.label, required this.value, this.isBold = false});

  final String label;
  final String value;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 12.5, color: dark ? Colors.white60 : Colors.black54),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w600,
            color: dark ? Colors.white : Colors.black87,
          ),
        ),
      ],
    );
  }
}

// -------------------------------------------------------------
// SUPPORT OPTIONS SHEET
// -------------------------------------------------------------
void showSupportOptionsSheet({
  required BuildContext context,
  required String orderNo,
  required String restaurantName,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      return Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 18),

            const Icon(Icons.support_agent_rounded, size: 48, color: AppColors.goldDeep),
            const SizedBox(height: 8),
            const Text(
              'Need Help?',
              style: TextStyle(fontFamily: 'BookEatSans', fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const Text(
              "We're here to assist you",
              style: TextStyle(fontFamily: 'BookEatSans', fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F7FA),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE8E8EE)),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/chef_cooking.png',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(width: 48, height: 48, color: AppColors.gold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order $orderNo',
                          style: const TextStyle(fontFamily: 'BookEatSans', fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '$restaurantName • Dine-In • 06 Sep 2026',
                          style: const TextStyle(fontFamily: 'BookEatSans', fontSize: 11.5, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            ListTile(
              leading: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFFD32F2F)),
              title: const Text('Live Chat Support', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Chat with DiniBee support team'),
              onTap: () {
                Navigator.pop(sheetCtx);
                Navigator.pushNamed(context, AppRoutes.connectingToSupport);
              },
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined, color: Color(0xFFE65100)),
              title: const Text('Raise an Issue', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Select issue category & get help'),
              onTap: () {
                Navigator.pop(sheetCtx);
                Navigator.pushNamed(context, AppRoutes.raiseIssueCategory);
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(sheetCtx),
                child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      );
    },
  );
}

// Additional Ticket Screens for backward compatibility
class RaiseIssueFormScreen extends StatelessWidget {
  const RaiseIssueFormScreen({super.key});
  @override
  Widget build(BuildContext context) => const RaiseIssueCategoryScreen();
}

class IssueSubmittedScreen extends StatelessWidget {
  const IssueSubmittedScreen({super.key});
  @override
  Widget build(BuildContext context) => const ChatClosedScreen();
}

class SupportTicketDetailScreen extends StatelessWidget {
  const SupportTicketDetailScreen({super.key});
  @override
  Widget build(BuildContext context) => const SupportLiveChatScreen();
}
