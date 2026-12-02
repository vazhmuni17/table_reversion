import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_theme.dart';
import '../../features/corporate/models/corporate_booking_models.dart';
import '../../features/corporate/state/corporate_negotiation_provider.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import 'corporate_quotation_builder_screen.dart';

class CorporateBookingDetailsScreen extends StatefulWidget {
  const CorporateBookingDetailsScreen({required this.bookingId, super.key});

  final String bookingId;

  @override
  State<CorporateBookingDetailsScreen> createState() => _CorporateBookingDetailsScreenState();
}

class _CorporateBookingDetailsScreenState extends State<CorporateBookingDetailsScreen> {
  CorporateBookingModel? _booking;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final prov = context.read<CorporateNegotiationProvider>();
      final item = await prov.getDetails(widget.bookingId);
      if (mounted) {
        setState(() {
          _booking = item;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _updateStatus(String status) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update to $status?'),
        content: Text('Are you sure you want to mark this corporate booking as $status?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final prov = context.read<CorporateNegotiationProvider>();
      await prov.updateStatus(widget.bookingId, status);
      await _fetchDetails();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Booking status updated to $status.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update status: $e'), backgroundColor: Colors.red),
        );
      }
    }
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Corporate Booking')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Corporate Booking')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(_error ?? 'Booking not found'),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _fetchDetails, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final b = _booking!;
    final statusColor = _getStatusColor(b.status);
    final isChangesRequested = b.status.toUpperCase() == 'CHANGES_REQUESTED';
    final isRequested = b.status.toUpperCase() == 'REQUESTED';
    final isQuoted = b.status.toUpperCase() == 'QUOTED';
    final isConfirmed = b.status.toUpperCase() == 'CONFIRMED';
    final isSeated = b.status.toUpperCase() == 'SEATED';

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkCanvas : const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(b.companyName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            Text(
              'Ref: ${b.bookingNumber}',
              style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _fetchDetails,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Status banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: statusColor, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status: ${b.status.replaceAll('_', ' ')}',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: statusColor),
                      ),
                      Text(
                        _getStatusDescription(b.status),
                        style: TextStyle(fontSize: 12, color: statusColor.withValues(alpha: 0.85)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Change request notes banner if present
          if (isChangesRequested && b.changeRequestNotes != null && b.changeRequestNotes!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFEDD5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.edit_note_rounded, color: Color(0xFFC2410C), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Customer Requested Changes',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF9A3412)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    b.changeRequestNotes!,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF7C2D12), height: 1.4),
                  ),
                ],
              ),
            ),
          ],

          // Rejection reason banner if rejected
          if (b.status.toUpperCase() == 'REJECTED' && b.rejectionReason != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFEE2E2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.cancel_outlined, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Text('Decline Reason', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Colors.red)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(b.rejectionReason!, style: const TextStyle(fontSize: 13, color: Color(0xFF991B1B))),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Event & Contact Details Card
          _buildCard(
            title: 'Event Details',
            icon: Icons.event_note_rounded,
            isDark: isDark,
            child: Column(
              children: [
                _buildDetailRow('Event Type', b.eventType, isDark),
                _buildDetailRow('Date & Time', '${b.eventDate} at ${b.startTime}', isDark),
                _buildDetailRow('Guest Count', '${b.guestCount} guests', isDark),
                _buildDetailRow(
                  'Estimated Budget',
                  b.estimatedBudget > 0 ? '₹${b.estimatedBudget.toInt()}' : 'Flexible',
                  isDark,
                ),
                if (b.additionalRequirements != null && b.additionalRequirements!.isNotEmpty)
                  _buildDetailRow('Requirements', b.additionalRequirements!, isDark),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Company & Contact Card
          _buildCard(
            title: 'Contact Information',
            icon: Icons.person_outline_rounded,
            isDark: isDark,
            child: Column(
              children: [
                _buildDetailRow('Company', b.companyName, isDark),
                _buildDetailRow('Contact Person', b.contactPerson, isDark),
                _buildDetailRow('Email', b.contactEmail, isDark),
                _buildDetailRow('Phone', b.contactPhone, isDark),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => launchUrl(Uri.parse('tel:${b.contactPhone}')),
                        icon: const Icon(Icons.phone_rounded, size: 16),
                        label: const Text('Call Contact'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => launchUrl(Uri.parse('https://wa.me/${b.contactPhone.replaceAll(RegExp(r'[^0-9]'), '')}')),
                        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Color(0xFF25D366)),
                        label: const Text('WhatsApp'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Live Table Availability Checker
          _buildAvailabilityCheck(b.guestCount, isDark),

          const SizedBox(height: 14),

          // Current Quotation Card
          if (b.currentQuotation != null)
            _buildQuotationCard(b.currentQuotation!, isDark)
          else
            _buildNoQuotationNotice(isDark),

          // Quotation Version History (if multiple versions)
          if (b.quotationHistory.length > 1) ...[
            const SizedBox(height: 14),
            _buildVersionHistory(b.quotationHistory, isDark),
          ],

          // Payment Confirmation Box if CONFIRMED
          if (isConfirmed || isSeated || b.status.toUpperCase() == 'COMPLETED') ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Payment Received',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF065F46)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Amount Paid: ₹${b.advancePaidAmount > 0 ? b.advancePaidAmount.toInt() : (b.currentQuotation?.totalAmount.toInt() ?? 0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF047857))),
                  if (b.paymentReference != null && b.paymentReference!.isNotEmpty)
                    Text('Payment Ref: ${b.paymentReference}', style: const TextStyle(fontSize: 12, color: Color(0xFF065F46))),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Actions
          if (isRequested || isChangesRequested || isQuoted) ...[
            ElevatedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CorporateQuotationBuilderScreen(booking: b),
                  ),
                );
                _fetchDetails();
              },
              icon: Icon(isRequested ? Icons.request_quote_rounded : Icons.edit_rounded, size: 18),
              label: Text(
                isRequested
                    ? 'Create & Send Quotation'
                    : (isChangesRequested ? 'Send Revised Quotation' : 'Revise Quotation'),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],

          if (isConfirmed) ...[
            ElevatedButton.icon(
              onPressed: () => _updateStatus('SEATED'),
              icon: const Icon(Icons.table_restaurant_rounded, size: 18),
              label: const Text('Mark Customer Seated', style: TextStyle(fontWeight: FontWeight.w800)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8A43E6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _updateStatus('CANCELLED'),
              icon: const Icon(Icons.cancel_outlined, size: 18, color: Colors.red),
              label: const Text('Cancel Booking', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],

          if (isSeated) ...[
            ElevatedButton.icon(
              onPressed: () => _updateStatus('COMPLETED'),
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Complete Event', style: TextStyle(fontWeight: FontWeight.w800)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  String _getStatusDescription(String status) {
    switch (status.toUpperCase()) {
      case 'REQUESTED':
        return 'Customer submitted request. Create and send a quotation.';
      case 'QUOTED':
        return 'Quotation sent. Awaiting customer review and acceptance.';
      case 'CHANGES_REQUESTED':
        return 'Customer requested revisions. Review notes and send updated quote.';
      case 'CONFIRMED':
        return 'Customer accepted quotation and completed payment.';
      case 'SEATED':
        return 'Guests have arrived and are currently dining.';
      case 'COMPLETED':
        return 'Event completed successfully.';
      case 'REJECTED':
        return 'Customer declined the quotation.';
      case 'CANCELLED':
        return 'Booking cancelled.';
      default:
        return '';
    }
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required Widget child,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: isDark ? Colors.white : const Color(0xFF1F2937),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: isDark ? Colors.white54 : const Color(0xFF6B7280),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF111827),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilityCheck(int guestCount, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.table_restaurant_outlined, color: Color(0xFF16A34A), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Capacity Check',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF15803D)),
                ),
                Text(
                  'Restaurant dining capacity supports $guestCount guests. Ensure sufficient table layout is blocked for this slot.',
                  style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white70 : const Color(0xFF166534)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoQuotationNotice(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 40, color: isDark ? Colors.white24 : Colors.black26),
          const SizedBox(height: 8),
          const Text('No Quotation Sent Yet', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 4),
          Text(
            'Create a quotation with menu items and per-person pricing.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildQuotationCard(CorporateQuotationModel q, bool isDark) {
    return _buildCard(
      title: 'Current Quotation (Version ${q.versionNumber})',
      icon: Icons.receipt_long_rounded,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (q.items.isNotEmpty) ...[
            const Text('Menu Items Included:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
            const SizedBox(height: 8),
            ...q.items.map((it) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Text('${it.quantity}x ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      Expanded(
                        child: Text(
                          it.itemName,
                          style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : const Color(0xFF374151)),
                        ),
                      ),
                      Text('₹${it.totalPrice.toInt()}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    ],
                  ),
                )),
            const Divider(height: 16),
          ],
          _buildPricingLine('Subtotal', '₹${q.subtotal.toInt()}', isDark),
          if (q.perPersonPrice > 0)
            _buildPricingLine('Per Person Rate', '₹${q.perPersonPrice.toInt()}/guest', isDark),
          _buildPricingLine('Taxes (${q.taxPercent}%)', '₹${q.taxAmount.toInt()}', isDark),
          if (q.additionalCharges > 0)
            _buildPricingLine('Additional Charges', '₹${q.additionalCharges.toInt()}', isDark),
          if (q.discountAmount > 0)
            _buildPricingLine('Discount', '-₹${q.discountAmount.toInt()}', isDark, color: Colors.green),
          const Divider(height: 12),
          _buildPricingLine('Total Amount', '₹${q.totalAmount.toInt()}', isDark, isBold: true),
          if (q.termsAndConditions != null && q.termsAndConditions!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Terms & Conditions:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: isDark ? Colors.white60 : Colors.black54)),
            const SizedBox(height: 2),
            Text(q.termsAndConditions!, style: TextStyle(fontSize: 11, color: isDark ? Colors.white38 : Colors.black54)),
          ],
        ],
      ),
    );
  }

  Widget _buildPricingLine(String label, String value, bool isDark, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 13 : 12,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
              color: isDark ? Colors.white70 : const Color(0xFF4B5563),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 14 : 12,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
              color: color ?? (isDark ? Colors.white : const Color(0xFF111827)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVersionHistory(List<CorporateQuotationModel> history, bool isDark) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('Quotation Version History (${history.length} versions)', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      children: history.map((q) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Version ${q.versionNumber} (${q.status})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              Text('Total: ₹${q.totalAmount.toInt()}', style: const TextStyle(fontSize: 12)),
            ],
          ),
        );
      }).toList(),
    );
  }
}
