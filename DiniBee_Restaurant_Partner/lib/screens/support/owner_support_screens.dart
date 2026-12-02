import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/app_routes.dart';
import '../../core/app_theme.dart';
import '../../widgets/ui_components.dart';
import 'owner_support_bridge.dart';

// -------------------------------------------------------------
// STEPPER WIDGET FOR RAISE AN ISSUE (1) Category -> (2) Details -> (3) Submit
// -------------------------------------------------------------
class _RaiseIssueStepperHeader extends StatelessWidget {
  const _RaiseIssueStepperHeader({required this.currentStep});

  final int currentStep; // 1, 2, 3

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStepItem(1, 'Category'),
          _buildLine(1),
          _buildStepItem(2, 'Details'),
          _buildLine(2),
          _buildStepItem(3, 'Submit'),
        ],
      ),
    );
  }

  Widget _buildStepItem(int step, String label) {
    final isActive = currentStep == step;
    final isDone = currentStep > step;

    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive
                ? AppColors.primary
                : isDone
                    ? const Color(0xFF2E7D32)
                    : Colors.grey.shade300,
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                : Text(
                    '$step',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isActive ? const Color(0xFF201700) : Colors.grey.shade700,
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
            color: isActive ? AppColors.ink : Colors.grey.shade600,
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
// SCREEN 2: HELP & SUPPORT HUB SCREEN
// -------------------------------------------------------------
class OwnerHelpSupportHubScreen extends StatelessWidget {
  const OwnerHelpSupportHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Support', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: PageFrame(
        padding: const EdgeInsets.all(16),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Banner Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2028) : const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: dark ? Colors.white12 : const Color(0xFFFFF0C2)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.headphones_rounded, size: 36, color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "We're here to help!",
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Get support for any issues related to your restaurant operations.',
                            style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.3),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const EmptySpace(18),

              // Options Navigation Cards List
              _buildSupportTile(
                context,
                icon: Icons.receipt_long_rounded,
                iconColor: const Color(0xFF1976D2),
                title: 'My Support Tickets',
                subtitle: 'View and track your raised tickets',
                onTap: () => Navigator.pushNamed(context, AppRoutes.mySupportTickets),
              ),
              const SizedBox(height: 10),
              _buildSupportTile(
                context,
                icon: Icons.add_circle_outline_rounded,
                iconColor: const Color(0xFFD32F2F),
                title: 'Raise a New Issue',
                subtitle: 'Report a problem or request help',
                highlighted: true,
                onTap: () => Navigator.pushNamed(context, AppRoutes.raiseIssueCategory),
              ),
              const SizedBox(height: 10),
              _buildSupportTile(
                context,
                icon: Icons.chat_bubble_outline_rounded,
                iconColor: const Color(0xFF0288D1),
                title: 'Live Chat Support',
                subtitle: 'Chat with our support team',
                onTap: () => Navigator.pushNamed(context, AppRoutes.liveChatSupport),
              ),
              const SizedBox(height: 10),
              _buildSupportTile(
                context,
                icon: Icons.email_outlined,
                iconColor: const Color(0xFF388E3C),
                title: 'Email Support',
                subtitle: 'Send us an email',
                onTap: () => Navigator.pushNamed(context, AppRoutes.emailSupport),
              ),
              const SizedBox(height: 10),
              _buildSupportTile(
                context,
                icon: Icons.help_outline_rounded,
                iconColor: const Color(0xFF7B1FA2),
                title: 'FAQs',
                subtitle: 'Find answers to common questions',
                onTap: () => showAppMessage(context, 'Opening Restaurant Partner FAQ guide...'),
              ),
              const EmptySpace(24),

              // Bottom Immediate Help Banner Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2028) : const Color(0xFFF7F7FA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: dark ? Colors.white12 : const Color(0xFFE8E8EE)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Need Immediate Help?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                          SizedBox(height: 2),
                          Text('Chat with our support team', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.liveChatSupport),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: const Color(0xFF201700),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      child: const Text('Start Chat', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildSupportTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool highlighted = false,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: dark ? const Color(0xFF1E2028) : Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: highlighted ? AppColors.primary : (dark ? Colors.white12 : const Color(0xFFECECF4)),
          width: highlighted ? 1.8 : 1.0,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        trailing: const Icon(Icons.chevron_right_rounded, size: 22, color: Colors.grey),
      ),
    );
  }
}

// -------------------------------------------------------------
// SCREEN 3: RAISE AN ISSUE - STEP 1: SELECT CATEGORY
// -------------------------------------------------------------
class RaiseOwnerIssueCategoryScreen extends StatelessWidget {
  const RaiseOwnerIssueCategoryScreen({super.key});

  static const _categories = [
    {'icon': Icons.event_note_outlined, 'label': 'Reservation / Booking Issue', 'color': Color(0xFFD32F2F)},
    {'icon': Icons.table_restaurant_outlined, 'label': 'Table Management Issue', 'color': Color(0xFF1976D2)},
    {'icon': Icons.fastfood_outlined, 'label': 'Food Order Issue', 'color': Color(0xFFE65100)},
    {'icon': Icons.shopping_bag_outlined, 'label': 'Takeaway Order Issue', 'color': Color(0xFFF57C00)},
    {'icon': Icons.confirmation_number_outlined, 'label': 'DiniTicket / Queue Issue', 'color': Color(0xFF7B1FA2)},
    {'icon': Icons.payments_outlined, 'label': 'Payment / Payout Issue', 'color': Color(0xFF388E3C)},
    {'icon': Icons.phone_android_outlined, 'label': 'App Technical Issue', 'color': Color(0xFF0288D1)},
    {'icon': Icons.restaurant_menu_outlined, 'label': 'Menu / Item Issue', 'color': Color(0xFFB78103)},
    {'icon': Icons.business_center_outlined, 'label': 'Profile / Business Issue', 'color': Color(0xFF5D4037)},
    {'icon': Icons.more_horiz_rounded, 'label': 'Other', 'color': Color(0xFF616161)},
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Raise an Issue', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          const _RaiseIssueStepperHeader(currentStep: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Issue Category',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, index) {
                      final item = _categories[index];
                      final label = item['label'] as String;
                      final icon = item['icon'] as IconData;
                      final color = item['color'] as Color;

                      return Material(
                        color: dark ? const Color(0xFF1E2028) : Colors.white,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: dark ? Colors.white12 : const Color(0xFFECECF4)),
                        ),
                        child: ListTile(
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.connectingToSupport,
                              arguments: {'category': label},
                            );
                          },
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icon, color: color, size: 20),
                          ),
                          title: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey),
                        ),
                      );
                    },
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
// SCREEN 4: RAISE AN ISSUE - STEP 2: ISSUE DETAILS FORM
// -------------------------------------------------------------
class RaiseOwnerIssueFormScreen extends StatefulWidget {
  const RaiseOwnerIssueFormScreen({super.key});

  @override
  State<RaiseOwnerIssueFormScreen> createState() => _RaiseOwnerIssueFormScreenState();
}

class _RaiseOwnerIssueFormScreenState extends State<RaiseOwnerIssueFormScreen> {
  final _subjectController = TextEditingController();
  final _descController = TextEditingController();
  late String _selectedCategory;
  bool _hasPhoto = false;

  static const _categories = [
    'Reservation / Booking Issue',
    'Table Management Issue',
    'Food Order Issue',
    'Takeaway Order Issue',
    'DiniTicket / Queue Issue',
    'Payment / Payout Issue',
    'App Technical Issue',
    'Menu / Item Issue',
    'Profile / Business Issue',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = 'Reservation / Booking Issue';
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final categoryArg = args?['category'] as String?;
    if (categoryArg != null && _categories.contains(categoryArg)) {
      _selectedCategory = categoryArg;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Raise an Issue', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          const _RaiseIssueStepperHeader(currentStep: 2),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category Dropdown
                  const Text('Issue Category', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: dark ? const Color(0xFF1E2028) : Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _categories
                        .map((cat) => DropdownMenuItem(value: cat, child: Text(cat, style: const TextStyle(fontSize: 13.5))))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCategory = val);
                    },
                  ),
                  const SizedBox(height: 18),

                  // Subject Input Field
                  const Text('Subject', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _subjectController,
                    decoration: InputDecoration(
                      hintText: 'e.g. Booking not showing in app',
                      filled: true,
                      fillColor: dark ? const Color(0xFF1E2028) : Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Describe your issue Textarea
                  const Text('Describe your issue', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _descController,
                    maxLines: 4,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText: 'Please provide more details about the issue...',
                      filled: true,
                      fillColor: dark ? const Color(0xFF1E2028) : Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Add Screenshot (Optional) Container Box
                  const Text('Add Screenshot (Optional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
                      setState(() => _hasPhoto = !_hasPhoto);
                      showAppMessage(context, _hasPhoto ? 'Screenshot attached!' : 'Screenshot removed.');
                    },
                    child: Container(
                      width: double.infinity,
                      height: 90,
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF1E2028) : const Color(0xFFFAFAFD),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _hasPhoto ? AppColors.primary : Colors.grey.shade400,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _hasPhoto ? Icons.check_circle_rounded : Icons.add_a_photo_outlined,
                            color: _hasPhoto ? AppColors.primary : Colors.grey,
                            size: 28,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _hasPhoto ? '1 Screenshot Attached (Tap to remove)' : 'Add Photo',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _hasPhoto ? AppColors.primary : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Next Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        final subj = _subjectController.text.trim().isEmpty ? 'Booking not showing in app' : _subjectController.text.trim();
                        final desc = _descController.text.trim().isEmpty
                            ? "Today's 7:00 PM booking is not showing in the reservations list. Please check and help."
                            : _descController.text.trim();

                        Navigator.pushNamed(
                          context,
                          AppRoutes.raiseIssueReview,
                          arguments: {
                            'category': _selectedCategory,
                            'subject': subj,
                            'description': desc,
                            'hasPhoto': _hasPhoto,
                          },
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: const Color(0xFF201700),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Next', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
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
// SCREEN 5: RAISE AN ISSUE - STEP 3: REVIEW & SUBMIT
// -------------------------------------------------------------
class RaiseOwnerIssueReviewScreen extends StatelessWidget {
  const RaiseOwnerIssueReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final category = args?['category'] as String? ?? 'Reservation / Booking Issue';
    final subject = args?['subject'] as String? ?? 'Booking not showing';
    final description = args?['description'] as String? ?? "Today's 7:00 PM booking is not showing in the reservations list...";
    final hasPhoto = args?['hasPhoto'] as bool? ?? true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Raise an Issue', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          const _RaiseIssueStepperHeader(currentStep: 3),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Review Your Issue',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 14),

                  // Review Summary Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2028) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dark ? Colors.white12 : const Color(0xFFECECF4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildReviewRow('Category', category),
                        const Divider(height: 20),
                        _buildReviewRow('Subject', subject),
                        const Divider(height: 20),
                        _buildReviewRow('Description', description),
                        if (hasPhoto) ...[
                          const Divider(height: 20),
                          const Text('Attachment', style: TextStyle(fontSize: 13, color: Colors.grey)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.image_outlined, size: 16, color: AppColors.primary),
                                    SizedBox(width: 6),
                                    Text('screenshot.png', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    SizedBox(width: 8),
                                    Icon(Icons.close_rounded, size: 14, color: Colors.grey),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Submit Issue Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () async {
                        final createdTicket = await OwnerSupportTicketBridge.instance.createTicket(
                          category: category,
                          subject: subject,
                          description: description,
                          attachmentPath: hasPhoto ? 'screenshot.png' : null,
                        );

                        if (!context.mounted) return;
                        Navigator.pushReplacementNamed(
                          context,
                          AppRoutes.issueSubmitted,
                          arguments: {'ticket': createdTicket},
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: const Color(0xFF201700),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Submit Issue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Back Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Back', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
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

  Widget _buildReviewRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.3)),
      ],
    );
  }
}

// -------------------------------------------------------------
// SCREEN 6: ISSUE SUBMITTED (SUCCESS SCREEN)
// -------------------------------------------------------------
class OwnerIssueSubmittedScreen extends StatelessWidget {
  const OwnerIssueSubmittedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ticket = OwnerSupportTicketBridge.instance.activeTicket;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Issue Submitted', style: TextStyle(fontWeight: FontWeight.w800)),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  // Green Circle Checkmark
                  Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE8F5E9),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded, color: Color(0xFF2E7D32), size: 48),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'Your issue has been submitted!',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Our support team will review your request and get back to you soon.',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),

                  // Ticket Details Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2028) : const Color(0xFFFFFBF0),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Ticket ID', style: TextStyle(color: Colors.grey, fontSize: 13.5)),
                            Text(
                              ticket?.ticketId ?? '—',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Category', style: TextStyle(color: Colors.grey, fontSize: 13.5)),
                            Text(ticket?.category ?? '—', style: const TextStyle(fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Status', style: TextStyle(color: Colors.grey, fontSize: 13.5)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE3F2FD),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'OPEN',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF1976D2)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Created On', style: TextStyle(color: Colors.grey, fontSize: 13.5)),
                            Text(ticket?.createdDate ?? '—', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Button 1: View Ticket
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (ticket != null) {
                          OwnerSupportTicketBridge.instance.selectTicket(ticket);
                        }
                        Navigator.pushReplacementNamed(context, AppRoutes.ticketDetails);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: const Color(0xFF201700),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('View Ticket', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Button 2: Back to Home
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pushNamedAndRemoveUntil(context, AppRoutes.dashboard, (route) => false),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Back to Home', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------
// SCREEN 7: MY SUPPORT TICKETS SCREEN
// -------------------------------------------------------------
class MySupportTicketsScreen extends StatefulWidget {
  const MySupportTicketsScreen({super.key});

  @override
  State<MySupportTicketsScreen> createState() => _MySupportTicketsScreenState();
}

class _MySupportTicketsScreenState extends State<MySupportTicketsScreen> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(OwnerSupportTicketBridge.instance.loadTickets);
  } // 0: All, 1: Open, 2: In Progress, 3: Resolved

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: OwnerSupportTicketBridge.instance,
      builder: (context, _) {
        final allTickets = OwnerSupportTicketBridge.instance.tickets;

        final filtered = allTickets.where((t) {
          if (_tabIndex == 1) return t.status == 'OPEN';
          if (_tabIndex == 2) return t.status == 'IN PROGRESS';
          if (_tabIndex == 3) return t.status == 'RESOLVED' || t.status == 'CLOSED';
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('My Support Tickets', style: TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_rounded),
                onPressed: () => Navigator.pushNamed(context, AppRoutes.raiseIssueCategory),
              ),
            ],
          ),
          body: PageFrame(
            scrollable: false,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Filter Tabs: All, Open, In Progress, Resolved
                Row(
                  children: [
                    _buildFilterChip('All', 0),
                    const SizedBox(width: 8),
                    _buildFilterChip('Open', 1),
                    const SizedBox(width: 8),
                    _buildFilterChip('In Progress', 2),
                    const SizedBox(width: 8),
                    _buildFilterChip('Resolved', 3),
                  ],
                ),
                const SizedBox(height: 16),

                // Tickets List
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Text(
                            'No tickets found in this tab.',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (ctx, index) {
                            final ticket = filtered[index];
                            final status = ticket.status;

                            Color statusColor = const Color(0xFF1976D2);
                            Color statusBg = const Color(0xFFE3F2FD);
                            if (status == 'IN PROGRESS') {
                              statusColor = const Color(0xFFE65100);
                              statusBg = const Color(0xFFFFF3E0);
                            } else if (status == 'RESOLVED') {
                              statusColor = const Color(0xFF2E7D32);
                              statusBg = const Color(0xFFE8F5E9);
                            } else if (status == 'CLOSED') {
                              statusColor = Colors.grey.shade700;
                              statusBg = Colors.grey.shade200;
                            }

                            return Material(
                              color: dark ? const Color(0xFF1E2028) : Colors.white,
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(color: dark ? Colors.white12 : const Color(0xFFECECF4)),
                              ),
                              child: ListTile(
                                onTap: () {
                                  OwnerSupportTicketBridge.instance.selectTicket(ticket);
                                  Navigator.pushNamed(context, AppRoutes.ticketDetails);
                                },
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                title: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      ticket.ticketId,
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: statusBg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: statusColor),
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(ticket.category, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 2),
                                    Text(ticket.createdDate, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                                  ],
                                ),
                                trailing: const Icon(Icons.chevron_right_rounded, size: 22, color: Colors.grey),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String label, int index) {
    final selected = _tabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tabIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: selected ? const Color(0xFF201700) : Colors.grey.shade700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------
// SCREEN 8, 11, 12: TICKET DETAILS SCREEN (With Timeline & Resolved state)
// -------------------------------------------------------------
class OwnerTicketDetailsScreen extends StatelessWidget {
  const OwnerTicketDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: OwnerSupportTicketBridge.instance,
      builder: (context, _) {
        final ticket = OwnerSupportTicketBridge.instance.activeTicket;
        if (ticket == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Ticket Details')),
            body: const Center(child: Text('Select a support ticket to view details.')),
          );
        }

        final isResolved = ticket.status == 'RESOLVED';
        final isInProgress = ticket.status == 'IN PROGRESS';

        Color statusColor = const Color(0xFF1976D2);
        Color statusBg = const Color(0xFFE3F2FD);
        if (isInProgress) {
          statusColor = const Color(0xFFE65100);
          statusBg = const Color(0xFFFFF3E0);
        } else if (isResolved) {
          statusColor = const Color(0xFF2E7D32);
          statusBg = const Color(0xFFE8F5E9);
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Ticket Details', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          body: PageFrame(
            scrollable: false,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Resolved Success Banner (Screen 12)
                        if (isResolved) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFA5D6A7)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32), size: 24),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Your issue has been resolved! If you are still facing the issue, you can reopen this ticket.',
                                    style: TextStyle(fontSize: 12, color: Color(0xFF1B5E20), fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Top Header Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ticket.ticketId,
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                                ),
                                Text(
                                  ticket.createdDate,
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                ticket.status,
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: statusColor),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Issue Information Card
                        const Text('Issue Information', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: dark ? const Color(0xFF1E2028) : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: dark ? Colors.white12 : const Color(0xFFECECF4)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const SizedBox(width: 90, child: Text('Category', style: TextStyle(fontSize: 13, color: Colors.grey))),
                                  Expanded(child: Text(ticket.category, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const SizedBox(width: 90, child: Text('Subject', style: TextStyle(fontSize: 13, color: Colors.grey))),
                                  Expanded(child: Text(ticket.subject, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(width: 90, child: Text('Description', style: TextStyle(fontSize: 13, color: Colors.grey))),
                                  Expanded(child: Text(ticket.description, style: const TextStyle(fontSize: 12.5, height: 1.35))),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Attachments are shown only when returned by the backend conversation API.
                        // Progress Timeline Section (Screen 11)
                        const Text('Ticket Progress', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: dark ? const Color(0xFF1E2028) : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: dark ? Colors.white12 : const Color(0xFFECECF4)),
                          ),
                          child: Column(
                            children: [
                              _buildTimelineItem('Issue Submitted', ticket.createdDate, isDone: true, isFirst: true),
                              _buildTimelineItem('Current Status', ticket.status, isCurrent: !isResolved, isDone: isResolved, isLast: true),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Action Buttons
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      if (isResolved) {
                        showAppMessage(context, 'Only support administrators can reopen resolved tickets.');
                      } else {
                        Navigator.pushNamed(context, AppRoutes.liveChatSupport);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isResolved ? Colors.white : AppColors.primary,
                      foregroundColor: isResolved ? AppColors.primary : const Color(0xFF201700),
                      side: isResolved ? const BorderSide(color: AppColors.primary, width: 1.5) : BorderSide.none,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      isResolved ? 'Reopen Ticket' : 'Add Reply',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTimelineItem(
    String title,
    String time, {
    String? subtitle,
    bool isDone = false,
    bool isCurrent = false,
    bool isFirst = false,
    bool isLast = false,
  }) {
    final dotColor = isDone
        ? const Color(0xFF2E7D32)
        : isCurrent
            ? const Color(0xFF1976D2)
            : Colors.grey.shade400;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor.withValues(alpha: 0.15),
                border: Border.all(color: dotColor, width: 2),
              ),
              child: Center(
                child: isDone
                    ? Icon(Icons.check_rounded, size: 12, color: dotColor)
                    : isCurrent
                        ? Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor))
                        : null,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 36,
                color: isDone ? const Color(0xFF2E7D32) : Colors.grey.shade300,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: TextStyle(fontSize: 13.5, fontWeight: isCurrent || isDone ? FontWeight.w800 : FontWeight.w500)),
                  Text(time, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
              ],
              const SizedBox(height: 14),
            ],
          ),
        ),
      ],
    );
  }
}

// -------------------------------------------------------------
// SCREEN 9: LIVE CHAT SUPPORT SCREEN
// -------------------------------------------------------------
class OwnerLiveChatSupportScreen extends StatefulWidget {
  const OwnerLiveChatSupportScreen({super.key});

  @override
  State<OwnerLiveChatSupportScreen> createState() => _OwnerLiveChatSupportScreenState();
}

class _OwnerLiveChatSupportScreenState extends State<OwnerLiveChatSupportScreen> {
  final _msgController = TextEditingController();
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    Future.microtask(_initializeChat);
  }

  Future<void> _initializeChat() async {
    try {
      await OwnerSupportTicketBridge.instance.ensureLiveChat();
      _refreshTimer?.cancel();
      _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        final ticket = OwnerSupportTicketBridge.instance.activeTicket;
        if (ticket != null) {
          OwnerSupportTicketBridge.instance.loadMessages(ticket.id);
        }
      });
    } catch (e) {
      if (!mounted) return;
      showAppMessage(context, e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _msgController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _msgController.text.trim();
    if (text.isNotEmpty) {
      try {
        await OwnerSupportTicketBridge.instance.addMessage(text);
        if (!mounted) return;
        _msgController.clear();
      } catch (e) {
        if (!mounted) return;
        showAppMessage(context, e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: OwnerSupportTicketBridge.instance,
      builder: (context, _) {
        final ticket = OwnerSupportTicketBridge.instance.activeTicket;
        final messages = ticket?.messages ?? [];

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.support_agent_rounded, size: 20, color: Color(0xFF201700)),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('DiniBee Support', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    Row(
                      children: [
                        Icon(Icons.circle, size: 8, color: Color(0xFF2E7D32)),
                        SizedBox(width: 4),
                        Text('Online', style: TextStyle(fontSize: 11, color: Color(0xFF2E7D32), fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          body: PageFrame(
            scrollable: false,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                // Chat Message Stream List
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    itemBuilder: (ctx, index) {
                      final msg = messages[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: msg.isSupport ? MainAxisAlignment.start : MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (msg.isSupport) ...[
                              const CircleAvatar(
                                radius: 14,
                                backgroundColor: AppColors.primary,
                                child: Icon(Icons.person_rounded, size: 16, color: Colors.black),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 480),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: msg.isSupport
                                      ? (dark ? const Color(0xFF262832) : const Color(0xFFF3F4F8))
                                      : AppColors.primary.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      msg.text,
                                      style: const TextStyle(fontSize: 13, height: 1.35),
                                    ),
                                    if (msg.hasImage) ...[
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          width: 140,
                                          height: 80,
                                          color: Colors.grey.shade300,
                                          child: const Center(
                                            child: Icon(Icons.image_rounded, size: 36, color: Colors.grey),
                                          ),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 4),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        msg.time,
                                        style: const TextStyle(fontSize: 10, color: Colors.grey),
                                      ),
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

                // Bottom Chat Input Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF1E2028) : Colors.white,
                    border: Border(top: BorderSide(color: dark ? Colors.white12 : const Color(0xFFE8E8EE))),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.attach_file_rounded, color: Colors.grey),
                        onPressed: () => showAppMessage(context, 'Select photo screenshot...'),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _msgController,
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            filled: true,
                            fillColor: dark ? const Color(0xFF2A2C38) : const Color(0xFFF5F6FA),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        icon: const Icon(Icons.send_rounded, color: AppColors.primary),
                        onPressed: _send,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// -------------------------------------------------------------
// SCREEN 10: EMAIL SUPPORT SCREEN
// -------------------------------------------------------------
class OwnerEmailSupportScreen extends StatefulWidget {
  const OwnerEmailSupportScreen({super.key});

  @override
  State<OwnerEmailSupportScreen> createState() => _OwnerEmailSupportScreenState();
}

class _OwnerEmailSupportScreenState extends State<OwnerEmailSupportScreen> {
  final _subjController = TextEditingController();
  final _msgController = TextEditingController();
  bool _hasPhoto = false;

  @override
  void dispose() {
    _subjController.dispose();
    _msgController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Email Support', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: PageFrame(
        padding: const EdgeInsets.all(18),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Recipient Card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2028) : const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.primary,
                      child: Icon(Icons.email_rounded, color: Color(0xFF201700), size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('DiniBee Support', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                          Text('support@dinibee.com', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const EmptySpace(18),

              // To Field (Readonly)
              const Text('To', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              TextField(
                readOnly: true,
                controller: TextEditingController(text: 'support@dinibee.com'),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: dark ? const Color(0xFF1E2028) : Colors.grey.shade100,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              // Subject Field
              const Text('Subject', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              TextField(
                controller: _subjController,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: dark ? const Color(0xFF1E2028) : Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              // Message Field
              const Text('Message', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              TextField(
                controller: _msgController,
                maxLines: 5,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: dark ? const Color(0xFF1E2028) : Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              // Attachment Box
              const Text('Add Attachment (Optional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () {
                  setState(() => _hasPhoto = !_hasPhoto);
                  showAppMessage(context, _hasPhoto ? 'Photo attached.' : 'Photo removed.');
                },
                child: Container(
                  width: double.infinity,
                  height: 80,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF1E2028) : const Color(0xFFFAFAFD),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _hasPhoto ? AppColors.primary : Colors.grey.shade400),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _hasPhoto ? Icons.check_circle_rounded : Icons.add_a_photo_outlined,
                        color: _hasPhoto ? AppColors.primary : Colors.grey,
                        size: 24,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _hasPhoto ? '1 Photo Attached' : 'Add Photo',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _hasPhoto ? AppColors.primary : Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Send Email Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () {
                    showAppMessage(context, 'Email sent to support@dinibee.com! We will get back to you shortly.');
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: const Color(0xFF201700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.send_rounded, size: 20),
                  label: const Text('Send Email', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      );
  }
}

// -------------------------------------------------------------
// STEP 2: CONNECTING TO SUPPORT SCREEN (RESTAURANT OWNER)
// -------------------------------------------------------------
class OwnerConnectingToSupportScreen extends StatefulWidget {
  const OwnerConnectingToSupportScreen({super.key});

  @override
  State<OwnerConnectingToSupportScreen> createState() => _OwnerConnectingToSupportScreenState();
}

class _OwnerConnectingToSupportScreenState extends State<OwnerConnectingToSupportScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRoutes.liveChatSupport);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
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
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withValues(alpha: 0.15),
                        ),
                      ),
                      Container(
                        width: 100,
                        height: 100,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.headset_mic_rounded,
                            size: 54,
                            color: Color(0xFF201700),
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
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Please wait while we connect you\nto our partner support team...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: dark ? Colors.white70 : const Color(0xFF5A5C60),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (index) {
                      return Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                  ),
                ],
              ),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2028) : const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: dark ? Colors.white12 : const Color(0xFFFFF0C2)),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Did you know?',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'You can share order IDs, payout details, and screenshots in chat for priority resolution.',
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
// STEPS 3, 4, 5: LIVE CHAT STREAM SCREEN (RESTAURANT OWNER)
// -------------------------------------------------------------
class OwnerSupportLiveChatScreen extends StatefulWidget {
  const OwnerSupportLiveChatScreen({super.key});

  @override
  State<OwnerSupportLiveChatScreen> createState() => _OwnerSupportLiveChatScreenState();
}

class _OwnerSupportLiveChatScreenState extends State<OwnerSupportLiveChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [
    {
      'isUser': false,
      'text': "Hi! 👋 Welcome to DiniBee Partner Support. You've selected Food Order Issue. How can I help you today?",
      'time': '9:42 AM',
    },
    {
      'isUser': true,
      'text': 'Hi, my idli item was missing in my order #247674633177330.',
      'time': '9:43 AM',
    },
    {
      'isUser': false,
      'text': "I'm sorry to hear that. Let me check your order details. Could you please share a photo of the received items?",
      'time': '9:44 AM',
    },
    {
      'isUser': true,
      'text': '',
      'image': 'assets/images/plat.png',
      'time': '9:46 AM',
    },
    {
      'isUser': false,
      'text': 'Thank you for sharing the photo. I have checked with the restaurant and confirmed that one idli was missed. We will process a refund of ₹67 to your original payment method within 3-5 business days.',
      'time': '9:48 AM',
    },
    {
      'isUser': true,
      'text': 'Thank you!',
      'time': '9:48 AM',
    },
    {
      'isUser': false,
      'text': 'Your refund request has been raised successfully.\n\nRefund Amount: ₹67\nReference ID: REF783920\nExpected time: 3-5 business days\n\nIs there anything else I can help you with?',
      'time': '9:50 AM',
    },
    {
      'isUser': true,
      'text': "No, that's all. Thank you!",
      'time': '9:50 AM',
    },
    {
      'isUser': false,
      'text': "You're welcome! 😊 Thank you for choosing DiniBee. Have a great day!",
      'time': '9:51 AM',
    },
  ];

  void _sendMessage() {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({
        'isUser': true,
        'text': text,
        'time': '9:52 AM',
      });
      _msgController.clear();
    });

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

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
                color: AppColors.primary,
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
                backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                foregroundColor: const Color(0xFF201700),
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
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2028) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dark ? Colors.white12 : const Color(0xFFE8E8EE)),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.fastfood_rounded, color: Color(0xFF8C6200), size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('Food Order Issue', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                      Text(
                        'Order #247674633177330',
                        style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => showAppMessage(context, 'Viewing Order #247674633177330 details'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('View Details', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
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
                            color: AppColors.primary,
                          ),
                          child: const Center(child: Text('🐝', style: TextStyle(fontSize: 14))),
                        ),
                      ],
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isUser
                                ? AppColors.primary
                                : (dark ? const Color(0xFF1E2028) : Colors.white),
                            borderRadius: BorderRadius.circular(16).copyWith(
                              bottomRight: isUser ? const Radius.circular(2) : null,
                              topLeft: !isUser ? const Radius.circular(2) : null,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: <Widget>[
                              if (text.isNotEmpty)
                                Text(
                                  text,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    fontWeight: isUser ? FontWeight.w600 : FontWeight.w400,
                                    color: isUser ? const Color(0xFF201700) : (dark ? Colors.white : const Color(0xFF10131A)),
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
                                      color: isUser ? const Color(0xFF664F00) : (dark ? Colors.white38 : Colors.black45),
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
              children: const <Widget>[
                Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32), size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Issue Resolved', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1B5E20))),
                      Text('This chat will be closed automatically in a few minutes.', style: TextStyle(fontSize: 10.5, color: Color(0xFF2E7D32))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2028) : Colors.white,
              border: Border(top: BorderSide(color: dark ? Colors.white12 : const Color(0xFFE0E0E8))),
            ),
            child: SafeArea(
              child: Row(
                children: <Widget>[
                  IconButton(
                    icon: const Icon(Icons.attach_file_rounded, color: Colors.grey),
                    onPressed: () => showAppMessage(context, 'Attachment added'),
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
                        color: AppColors.primary,
                      ),
                      child: const Center(
                        child: Icon(Icons.send_rounded, color: Color(0xFF201700), size: 18),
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
// STEP 6: CHAT CLOSED SCREEN (RESTAURANT OWNER)
// -------------------------------------------------------------
class OwnerSupportChatClosedScreen extends StatelessWidget {
  const OwnerSupportChatClosedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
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
                  const Text(
                    'Thank You!',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your issue has been resolved.',
                    style: TextStyle(fontSize: 13.5, color: dark ? Colors.white70 : const Color(0xFF5A5C60)),
                  ),
                  const SizedBox(height: 24),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2028) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dark ? Colors.white12 : const Color(0xFFE8E8EE)),
                    ),
                    child: Column(
                      children: const <Widget>[
                        _OwnerSummaryRow(label: 'Order No', value: '#247674633177330', isBold: true),
                        Divider(height: 16),
                        _OwnerSummaryRow(label: 'Category', value: 'Food Order Issue'),
                        Divider(height: 16),
                        _OwnerSummaryRow(label: 'Resolved On', value: '06 Sep 2026, 09:51 AM'),
                        Divider(height: 16),
                        _OwnerSummaryRow(label: 'Chat Duration', value: '9 minutes'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text(
                    'If you face any further issues,\nyou can start a new chat anytime.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: dark ? Colors.white60 : Colors.black54, height: 1.4),
                  ),
                ],
              ),

              Column(
                children: <Widget>[
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pushNamedAndRemoveUntil(
                        context,
                        AppRoutes.dashboard,
                        (_) => false,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: const Color(0xFF201700),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Back to Dashboard', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pushNamedAndRemoveUntil(
                        context,
                        AppRoutes.helpSupport,
                        (_) => false,
                      ),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Help & Support', style: TextStyle(fontWeight: FontWeight.w800)),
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

class _OwnerSummaryRow extends StatelessWidget {
  const _OwnerSummaryRow({required this.label, required this.value, this.isBold = false});

  final String label;
  final String value;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(label, style: TextStyle(fontSize: 12.5, color: dark ? Colors.white60 : Colors.black54)),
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
