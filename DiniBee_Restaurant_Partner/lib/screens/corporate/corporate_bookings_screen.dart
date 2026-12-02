import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../features/corporate/models/corporate_booking_models.dart';
import '../../features/corporate/state/corporate_negotiation_provider.dart';
import '../../features/session/state/owner_session_provider.dart';
import 'corporate_booking_details_screen.dart';
import 'corporate_quotation_builder_screen.dart';

class CorporateBookingsScreen extends StatefulWidget {
  const CorporateBookingsScreen({super.key});

  @override
  State<CorporateBookingsScreen> createState() => _CorporateBookingsScreenState();
}

class _CorporateBookingsScreenState extends State<CorporateBookingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = context.read<OwnerSessionProvider>();
      if (session.isAuthenticated && session.hasRestaurant) {
        final prov = context.read<CorporateNegotiationProvider>();
        prov.updateContext(session.token, session.session?.restaurantId);
        prov.loadBookings();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'REQUESTED':
        return const Color(0xFFFF8A00);
      case 'QUOTED':
        return const Color(0xFF2864FF);
      case 'CHANGES_REQUESTED':
        return const Color(0xFFE65100);
      case 'CONFIRMED':
        return const Color(0xFF23A33B);
      case 'SEATED':
        return const Color(0xFF8A43E6);
      case 'COMPLETED':
        return const Color(0xFF0D9488);
      case 'REJECTED':
      case 'CANCELLED':
        return const Color(0xFFFF3038);
      default:
        return const Color(0xFF6B7280);
    }
  }

  String _formatStatusLabel(String status) {
    switch (status.toUpperCase()) {
      case 'REQUESTED':
        return 'Pending Quote';
      case 'QUOTED':
        return 'Quotation Sent';
      case 'CHANGES_REQUESTED':
        return 'Changes Requested';
      case 'CONFIRMED':
        return 'Confirmed';
      case 'SEATED':
        return 'Seated';
      case 'COMPLETED':
        return 'Completed';
      case 'REJECTED':
        return 'Customer Declined';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  List<CorporateBookingModel> _filterList(List<CorporateBookingModel> list, int tabIndex) {
    switch (tabIndex) {
      case 0: // Pending Requests
        return list.where((b) => b.status.toUpperCase() == 'REQUESTED').toList();
      case 1: // Quoted
        return list.where((b) => b.status.toUpperCase() == 'QUOTED').toList();
      case 2: // Changes Requested
        return list.where((b) => b.status.toUpperCase() == 'CHANGES_REQUESTED').toList();
      case 3: // Confirmed / Live
        return list.where((b) => ['CONFIRMED', 'SEATED'].contains(b.status.toUpperCase())).toList();
      case 4: // Completed
        return list.where((b) => b.status.toUpperCase() == 'COMPLETED').toList();
      case 5: // History / All
      default:
        return list;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CorporateNegotiationProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkCanvas : const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text('Corporate Bookings', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        centerTitle: false,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: () => provider.loadBookings(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: isDark ? Colors.white60 : Colors.black54,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: [
            Tab(
              child: Row(
                children: [
                  const Text('Requests'),
                  if (provider.pendingRequestsCount > 0) ...[
                    const SizedBox(width: 6),
                    _buildBadge('${provider.pendingRequestsCount}', AppColors.warning),
                  ],
                ],
              ),
            ),
            const Tab(text: 'Quoted'),
            Tab(
              child: Row(
                children: [
                  const Text('Revisions'),
                  if (provider.changesRequestedCount > 0) ...[
                    const SizedBox(width: 6),
                    _buildBadge('${provider.changesRequestedCount}', const Color(0xFFE65100)),
                  ],
                ],
              ),
            ),
            Tab(
              child: Row(
                children: [
                  const Text('Confirmed'),
                  if (provider.confirmedCount > 0) ...[
                    const SizedBox(width: 6),
                    _buildBadge('${provider.confirmedCount}', AppColors.success),
                  ],
                ],
              ),
            ),
            const Tab(text: 'Completed'),
            const Tab(text: 'All Bookings'),
          ],
        ),
      ),
      body: provider.loading && provider.bookings.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: List.generate(6, (index) {
                final filtered = _filterList(provider.bookings, index);
                if (filtered.isEmpty) {
                  return _buildEmptyState(index, isDark);
                }
                return RefreshIndicator(
                  onRefresh: () => provider.loadBookings(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _buildBookingCard(filtered[i], isDark),
                  ),
                );
              }),
            ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildEmptyState(int tabIndex, bool isDark) {
    String title;
    String subtitle;
    IconData icon;

    switch (tabIndex) {
      case 0:
        title = 'No New Requests';
        subtitle = 'When a company requests a corporate booking, it will appear here.';
        icon = Icons.inbox_outlined;
        break;
      case 1:
        title = 'No Quoted Bookings';
        subtitle = 'Bookings awaiting customer acceptance will appear here.';
        icon = Icons.send_outlined;
        break;
      case 2:
        title = 'No Revision Requests';
        subtitle = 'Customer requests for quotation adjustments will appear here.';
        icon = Icons.edit_note_rounded;
        break;
      case 3:
        title = 'No Confirmed Bookings';
        subtitle = 'Bookings confirmed with advance payment will appear here.';
        icon = Icons.check_circle_outline_rounded;
        break;
      case 4:
        title = 'No Completed Events';
        subtitle = 'Completed corporate dining events will appear here.';
        icon = Icons.task_alt_rounded;
        break;
      default:
        title = 'No Corporate Bookings';
        subtitle = 'Corporate event and team dining requests will be listed here.';
        icon = Icons.business_center_outlined;
        break;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: isDark ? Colors.white24 : Colors.black26),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white38 : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingCard(CorporateBookingModel item, bool isDark) {
    final statusColor = _getStatusColor(item.status);
    final isPendingQuote = item.status.toUpperCase() == 'REQUESTED';
    final isChangesRequested = item.status.toUpperCase() == 'CHANGES_REQUESTED';

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isChangesRequested
              ? const Color(0xFFFF8A00).withValues(alpha: 0.5)
              : (isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
          width: isChangesRequested ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CorporateBookingDetailsScreen(bookingId: item.id),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Company name & status badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.business_rounded, size: 16, color: AppColors.primary),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.companyName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: isDark ? Colors.white : const Color(0xFF111827),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Ref: ${item.bookingNumber} · ${item.eventType}',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white54 : const Color(0xFF6B7280),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        _formatStatusLabel(item.status),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),

                // Event info row: Date, Time, Guests, Budget
                Row(
                  children: [
                    _buildInfoColumn(
                      Icons.calendar_today_rounded,
                      'Date',
                      item.eventDate,
                      isDark,
                    ),
                    _buildInfoColumn(
                      Icons.schedule_rounded,
                      'Time',
                      item.startTime,
                      isDark,
                    ),
                    _buildInfoColumn(
                      Icons.people_outline_rounded,
                      'Guests',
                      '${item.guestCount}',
                      isDark,
                    ),
                    _buildInfoColumn(
                      Icons.currency_rupee_rounded,
                      'Budget',
                      item.estimatedBudget > 0 ? '₹${item.estimatedBudget.toInt()}' : 'Flexible',
                      isDark,
                    ),
                  ],
                ),

                // If changes requested, show note callout
                if (isChangesRequested && item.changeRequestNotes != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFFEDD5)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.edit_note_rounded, size: 18, color: Color(0xFFC2410C)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Customer note: "${item.changeRequestNotes}"',
                            style: const TextStyle(
                              color: Color(0xFF9A3412),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Action buttons
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CorporateBookingDetailsScreen(bookingId: item.id),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('View Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                    if (isPendingQuote || isChangesRequested) ...[
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CorporateQuotationBuilderScreen(booking: item),
                            ),
                          );
                        },
                        icon: Icon(isChangesRequested ? Icons.edit_rounded : Icons.request_quote_rounded, size: 14),
                        label: Text(
                          isChangesRequested ? 'Revise Quotation' : 'Create Quotation',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoColumn(IconData icon, String label, String value, bool isDark) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: isDark ? Colors.white38 : const Color(0xFF9CA3AF)),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white38 : const Color(0xFF9CA3AF),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
              color: isDark ? Colors.white : const Color(0xFF374151),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
