import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/network/api_config.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/app_models.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/finance/state/finance_provider.dart';
import '../../features/finance/presentation/pay_bills_screen.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';
import '../../core/owner_notification_service.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  int _selected = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final restaurant = context.watch<RestaurantOperationsProvider>();
    final Map<String, List<Reservation>> grouped = {};
    for (var r in restaurant.reservations) {
      grouped.putIfAbsent(r.phone, () => []).add(r);
    }
    final _customers = grouped.entries.map((e) {
      final resList = e.value;
      final first = resList.first;
      final totalSpent = resList.fold<int>(0, (sum, item) => sum + item.finalPayableAmount);
      final type = first.type == BookingType.corporate ? 'Company' 
                : (first.type == BookingType.group ? 'Group Host' : 'Regular');
      return _CustomerRecord(first.name, type, first.phone, '${resList.length} bookings · ₹$totalSpent');
    }).toList();

    const tabs = <String>['All', 'Regular', 'Group Hosts', 'Corporate', 'Companies'];
    final filtered = _customers.where((customer) {
      final typeMatches = _selected == 0 ||
          (_selected == 1 && customer.type == 'Regular') ||
          (_selected == 2 && customer.type == 'Group Host') ||
          (_selected == 3 && (customer.type == 'Corporate Contact' || customer.type == 'Corporate')) ||
          (_selected == 4 && customer.type == 'Company');
      final queryMatches = _query.isEmpty ||
          '${customer.name} ${customer.type} ${customer.phone}'
              .toLowerCase()
              .contains(_query.toLowerCase());
      return typeMatches && queryMatches;
    }).toList(growable: false);

    return _CommonScaffold(
      title: 'Customers',
      subtitle: 'Booking, order, payment and review history',
      onRootSelected: widget.onRootSelected,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Search customer, company or phone',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
            ),
          ),
          const SizedBox(height: 10),
          _HorizontalFilters(
            labels: tabs,
            selected: _selected,
            onSelected: (index) => setState(() => _selected = index),
          ),
          const SizedBox(height: 12),
          ...filtered.map(
            (customer) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SurfaceCard(
                child: Row(
                  children: [
                    AppIconBadge(
                      icon: customer.type == 'Company'
                          ? Icons.business_outlined
                          : customer.type == 'Group Host'
                              ? Icons.groups_2_outlined
                              : Icons.person_outline_rounded,
                      color: customer.type == 'Company'
                          ? AppColors.purple
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(customer.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink)),
                          Text('${customer.type} · ${customer.phone}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 8.5, color: AppColors.body)),
                          Text(customer.history,
                              style: const TextStyle(
                                  fontSize: 8.5, color: AppColors.success)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'View history',
                      onPressed: () => showAppMessage(
                        context,
                        '${customer.name} history opened.',
                      ),
                      icon: const Icon(Icons.chevron_right_rounded, size: 19),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    final finance = context.watch<FinanceProvider>();

    if (session.isAuthenticated && session.hasRestaurant) {
      finance.updateContext(session.token!, session.session!.restaurantId);
      if (!finance.isLoading && finance.payments.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            context.read<FinanceProvider>().loadFinanceData();
          }
        });
      }
    }
    final payments = finance.payments.map((p) => _PaymentRecord(
      p['id']?.toString() ?? '',
      p['customer_name']?.toString() ?? 'Customer',
      p['gateway_session_id']?.toString() ?? 'Provider',
      ((p['amount'] as num?)?.toInt() ?? 0),
      p['status']?.toString() ?? 'Unknown'
    )).toList();

    const filters = <String>['All', 'PENDING', 'PARTIALLY_PAID', 'SUCCESS', 'FAILED', 'REFUNDED'];
    final visible = _selected == 0
        ? payments
        : payments
            .where((payment) => payment.status.toUpperCase() == filters[_selected])
            .toList(growable: false);

    final total = payments.fold(0, (sum, p) => sum + p.amount);
    final pending = payments.where((p) => p.status == 'PENDING').fold(0, (sum, p) => sum + p.amount);
    final paid = payments.where((p) => p.status == 'SUCCESS').fold(0, (sum, p) => sum + p.amount);
    final refunded = payments.where((p) => p.status == 'REFUNDED').fold(0, (sum, p) => sum + p.amount);

    return _CommonScaffold(
      title: 'Payments',
      subtitle: 'Payments across every enabled business service',
      onRootSelected: widget.onRootSelected,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (session.isAuthenticated && session.hasRestaurant)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FilledButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => PayBillsScreen(token: session.token!, restaurantId: session.session!.restaurantId),
                )),
                icon: const Icon(Icons.receipt_long),
                label: const Text('Pay Bills'),
              ),
            ),
          _MetricsWrap(
            metrics: [
              _Metric('Total', '₹$total', Icons.account_balance_wallet_outlined, AppColors.info),
              _Metric('Pending', '₹$pending', Icons.schedule_outlined, AppColors.warning),
              _Metric('Paid', '₹$paid', Icons.task_alt_rounded, AppColors.success),
              _Metric('Refunded', '₹$refunded', Icons.replay_rounded, AppColors.body),
            ],
          ),
          const SizedBox(height: 12),
          _HorizontalFilters(
            labels: filters,
            selected: _selected,
            onSelected: (index) => setState(() => _selected = index),
          ),
          const SizedBox(height: 12),
          if (finance.isLoading)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else if (visible.isEmpty)
            const SurfaceCard(child: Center(child: Text('No payments in this status.')))
          else
            ...visible.map(
              (payment) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SurfaceCard(
                  child: Row(
                    children: [
                      AppIconBadge(
                        icon: Icons.payments_outlined,
                        color: _statusColor(payment.status),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${payment.id} · ${payment.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink)),
                            Text(payment.source,
                                style: const TextStyle(
                                    fontSize: 8.5, color: AppColors.body)),
                            Text(payment.status,
                                style: TextStyle(
                                    fontSize: 8.5,
                                    color: _statusColor(payment.status))),
                          ],
                        ),
                      ),
                      Text('₹${payment.amount}',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  int _selected = 0;
  final List<_InvoiceRecord> _createdInvoices = <_InvoiceRecord>[];
  final Map<String, String> _statusOverrides = <String, String>{};

  List<_InvoiceRecord> _buildLiveInvoices(RestaurantOperationsProvider restaurant) {
    // 1. Filter corporate reservations if any exist
    final corporateReservations = restaurant.reservations
        .where((r) =>
            r.type == BookingType.corporate ||
            r.type.name.toLowerCase() == 'corporate')
        .toList();

    // If corporate reservations exist in backend, show them.
    // If no corporate reservations exist yet, show all live reservations from the backend
    // so the partner sees real live diner and booking invoices instead of empty/mock data!
    final sourceReservations = corporateReservations.isNotEmpty
        ? corporateReservations
        : restaurant.reservations;

    final liveInvoices = sourceReservations.map((r) {
      final rawId = r.id.replaceAll('#', '').trim();
      final shortId = rawId.length >= 8
          ? rawId.substring(0, 8).toUpperCase()
          : rawId.toUpperCase();
      final num = 'INV-${shortId.isNotEmpty ? shortId : 'RES'}';

      // Live amount from backend or calculate from guest count
      final amount = r.paymentAmount > 0
          ? r.paymentAmount
          : (r.budget > 0
              ? r.budget.toInt()
              : (r.guests > 0 ? r.guests * 800 : 1600));

      final overrideStatus = _statusOverrides[num];
      final status = overrideStatus ??
          (r.paymentStatus == BookingPaymentStatus.paid
              ? 'Paid'
              : (r.status == ReservationStatus.cancelled ||
                      r.status == ReservationStatus.noShow
                  ? 'Cancelled'
                  : (r.status == ReservationStatus.completed
                      ? 'Paid'
                      : (r.paymentStatus == BookingPaymentStatus.partiallyPaid
                          ? 'Sent'
                          : (r.status == ReservationStatus.confirmed
                              ? 'Sent'
                              : 'Draft')))));

      final event = r.event.trim().isNotEmpty
          ? r.event.trim()
          : (r.type == BookingType.corporate
              ? 'Corporate Event'
              : (r.type == BookingType.group
                  ? 'Group Dining Event'
                  : 'Table Reservation (${r.guests} Guests)'));

      final dateStr = r.date.trim().isNotEmpty ? r.date.trim() : 'Today';

      return _InvoiceRecord(
        num,
        r.name.trim().isNotEmpty ? r.name.trim() : 'Customer #$shortId',
        event,
        amount,
        dateStr,
        dateStr,
        status,
        guests: r.guests,
        paymentTerms: 'Net 15',
        bookingId: r.id,
      );
    }).toList();

    // Prepend any manually created invoices and deduplicate by invoice number
    final existingNumbers = _createdInvoices.map((i) => i.number).toSet();
    return <_InvoiceRecord>[
      ..._createdInvoices,
      ...liveInvoices.where((i) => !existingNumbers.contains(i.number)),
    ];
  }

  void _sendInvoice(_InvoiceRecord invoice) {
    setState(() {
      _statusOverrides[invoice.number] = 'Sent';
      final index =
          _createdInvoices.indexWhere((i) => i.number == invoice.number);
      if (index >= 0) {
        _createdInvoices[index] = invoice.copyWith(status: 'Sent');
      }
    });
    showAppMessage(context, 'Invoice ${invoice.number} sent to ${invoice.company}.');
  }

  void _markAsPaid(_InvoiceRecord invoice) {
    setState(() {
      _statusOverrides[invoice.number] = 'Paid';
      final index =
          _createdInvoices.indexWhere((i) => i.number == invoice.number);
      if (index >= 0) {
        _createdInvoices[index] = invoice.copyWith(status: 'Paid');
      }
    });
    showAppMessage(context, 'Invoice ${invoice.number} marked as Paid.');
  }

  Future<void> _downloadOrPrintInvoice(
    BuildContext context,
    _InvoiceRecord invoice, {
    bool isPrint = false,
  }) async {
    try {
      final doc = pw.Document();
      final subtotal = (invoice.amount / 1.05).round();
      final gst = invoice.amount - subtotal;

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (_) => pw.Padding(
            padding: const pw.EdgeInsets.all(32),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('DiniBee Restaurant Partner',
                            style: const pw.TextStyle(
                                fontSize: 22,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.orange800)),
                        pw.SizedBox(height: 4),
                        pw.Text('Tax Invoice / Corporate Billing',
                            style: const pw.TextStyle(
                                fontSize: 12, color: PdfColors.grey700)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('INVOICE',
                            style: const pw.TextStyle(
                                fontSize: 18,
                                fontWeight: pw.FontWeight.bold)),
                        pw.Text(invoice.number,
                            style: const pw.TextStyle(
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.blueGrey800)),
                        pw.SizedBox(height: 4),
                        pw.Text('Status: ${invoice.status.toUpperCase()}',
                            style: const pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                pw.Divider(thickness: 1.5, color: PdfColors.grey400),
                pw.SizedBox(height: 14),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Billed To:',
                            style: const pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey600)),
                        pw.SizedBox(height: 2),
                        pw.Text(invoice.company,
                            style: const pw.TextStyle(
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold)),
                        pw.Text('Event: ${invoice.event}',
                            style: const pw.TextStyle(fontSize: 11)),
                        pw.Text('Guests: ${invoice.guests} Pax',
                            style: const pw.TextStyle(fontSize: 11)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('Invoice Date: ${invoice.issueDate}',
                            style: const pw.TextStyle(fontSize: 10)),
                        pw.Text('Due Date: ${invoice.dueDate}',
                            style: const pw.TextStyle(fontSize: 10)),
                        pw.Text('Payment Terms: ${invoice.paymentTerms}',
                            style: const pw.TextStyle(fontSize: 10)),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.TableHelper.fromTextArray(
                  headers: const [
                    'Description',
                    'Qty / Guests',
                    'Unit Rate',
                    'Amount (INR)'
                  ],
                  data: [
                    [
                      '${invoice.event} - Banquet & Dining Package',
                      '${invoice.guests} Guests',
                      'INR ${(invoice.amount / (invoice.guests > 0 ? invoice.guests : 1)).round()}',
                      'INR $subtotal',
                    ],
                    [
                      'GST (5% Restaurant / Catering)',
                      '5%',
                      '-',
                      'INR $gst',
                    ],
                  ],
                  headerStyle: const pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: 10),
                  cellStyle: const pw.TextStyle(fontSize: 10),
                  headerDecoration:
                      const pw.BoxDecoration(color: PdfColors.grey200),
                ),
                pw.SizedBox(height: 16),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Subtotal: INR $subtotal',
                          style: const pw.TextStyle(fontSize: 11)),
                      pw.Text('GST (5%): INR $gst',
                          style: const pw.TextStyle(fontSize: 11)),
                      pw.SizedBox(height: 6),
                      pw.Text('Grand Total: INR ${invoice.amount}',
                          style: const pw.TextStyle(
                              fontSize: 15,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.orange900)),
                    ],
                  ),
                ),
                pw.Spacer(),
                pw.Divider(color: PdfColors.grey300),
                pw.Center(
                  child: pw.Text(
                      'Thank you for dining with DiniBee Partner! For billing queries, contact partner@dinibee.tech',
                      style: const pw.TextStyle(
                          fontSize: 9, color: PdfColors.grey600)),
                ),
              ],
            ),
          ),
        ),
      );

      final bytes = await doc.save();
      if (isPrint) {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => bytes,
          name: 'Invoice_${invoice.number}',
        );
        if (context.mounted) showAppMessage(context, 'Print preview opened.');
      } else {
        await Printing.sharePdf(
            bytes: bytes, filename: 'Invoice_${invoice.number}.pdf');
        if (context.mounted) {
          showAppMessage(context, 'Invoice PDF downloaded / ready to share.');
        }
      }
    } catch (_) {
      if (context.mounted) {
        showAppMessage(context, 'Unable to generate PDF invoice.');
      }
    }
  }

  Future<void> _openGenerateInvoiceDialog(
    BuildContext context,
    RestaurantOperationsProvider restaurant,
  ) async {
    final companyController = TextEditingController();
    final eventController = TextEditingController(text: 'Corporate Dinner');
    final amountController = TextEditingController(text: '12000');
    final guestsController = TextEditingController(text: '15');

    String selectedTerms = 'Net 15';
    String selectedStatus = 'Draft';
    final DateTime issueDate = DateTime.now();
    DateTime dueDate = DateTime.now().add(const Duration(days: 15));
    Reservation? selectedReservation;

    final availableReservations = restaurant.reservations;

    final created = await showDialog<_InvoiceRecord>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.receipt_long_rounded, color: AppColors.primary, size: 24),
                SizedBox(width: 8),
                Text('Generate Corporate Invoice',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (availableReservations.isNotEmpty) ...[
                      const Text('Link to Booking (Optional)',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.body)),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<Reservation?>(
                        value: selectedReservation,
                        isExpanded: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        hint: const Text('Select a booking or enter manually',
                            style: TextStyle(fontSize: 12)),
                        items: [
                          const DropdownMenuItem<Reservation?>(
                            value: null,
                            child: Text('Custom Corporate Invoice',
                                style: TextStyle(fontSize: 12)),
                          ),
                          ...availableReservations.map(
                            (r) => DropdownMenuItem<Reservation?>(
                              value: r,
                              child: Text(
                                '${r.id.substring(0, r.id.length >= 8 ? 8 : r.id.length).toUpperCase()} - ${r.name} (${r.guests} guests)',
                                style: const TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (res) {
                          setDialogState(() {
                            selectedReservation = res;
                            if (res != null) {
                              companyController.text = res.name;
                              eventController.text =
                                  '${res.type.name.toUpperCase()} Event';
                              guestsController.text = '${res.guests}';
                              amountController.text = '${res.guests * 800}';
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    const Text('Company / Client Name *',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.body)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: companyController,
                      decoration: InputDecoration(
                        hintText: 'e.g. Infosys / Tata Consultancy Services',
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Event / Purpose *',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.body)),
                              const SizedBox(height: 4),
                              TextField(
                                controller: eventController,
                                decoration: InputDecoration(
                                  hintText: 'e.g. Annual Team Dinner',
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Guests *',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.body)),
                              const SizedBox(height: 4),
                              TextField(
                                controller: guestsController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  hintText: '15',
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Total Amount (₹) *',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.body)),
                              const SizedBox(height: 4),
                              TextField(
                                controller: amountController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  prefixText: '₹ ',
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Payment Terms',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.body)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                value: selectedTerms,
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'Net 15',
                                      child: Text('Net 15 days',
                                          style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(
                                      value: 'Net 30',
                                      child: Text('Net 30 days',
                                          style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(
                                      value: 'Due on Receipt',
                                      child: Text('Due on Receipt',
                                          style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(
                                      value: '50% Advance',
                                      child: Text('50% Advance',
                                          style: TextStyle(fontSize: 12))),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    setDialogState(() => selectedTerms = v);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Initial Status',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.body)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                value: selectedStatus,
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'Draft',
                                      child: Text('Draft',
                                          style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(
                                      value: 'Sent',
                                      child: Text('Sent',
                                          style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(
                                      value: 'Paid',
                                      child: Text('Paid',
                                          style: TextStyle(fontSize: 12))),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    setDialogState(() => selectedStatus = v);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Due Date',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.body)),
                              const SizedBox(height: 4),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                                icon: const Icon(Icons.calendar_today_outlined,
                                    size: 14),
                                label: Text(
                                  '${dueDate.day}/${dueDate.month}/${dueDate.year}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: dialogCtx,
                                    initialDate: dueDate,
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now()
                                        .add(const Duration(days: 365)),
                                  );
                                  if (picked != null) {
                                    setDialogState(() => dueDate = picked);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Cancel'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.check_rounded, size: 16),
                label: const Text('Create & Generate'),
                onPressed: () {
                  final company = companyController.text.trim();
                  final event = eventController.text.trim();
                  final amount =
                      int.tryParse(amountController.text.trim()) ?? 0;
                  final guests =
                      int.tryParse(guestsController.text.trim()) ?? 10;

                  if (company.isEmpty) {
                    showAppMessage(
                        dialogCtx, 'Please enter company or client name.');
                    return;
                  }
                  if (amount <= 0) {
                    showAppMessage(dialogCtx, 'Please enter a valid amount.');
                    return;
                  }

                  final issueStr =
                      '${issueDate.day.toString().padLeft(2, '0')} ${_monthName(issueDate.month)} ${issueDate.year}';
                  final dueStr =
                      '${dueDate.day.toString().padLeft(2, '0')} ${_monthName(dueDate.month)} ${dueDate.year}';
                  final numSuffix =
                      (DateTime.now().millisecondsSinceEpoch % 10000)
                          .toString()
                          .padLeft(4, '0');
                  final invoiceNum = 'INV-CORP-$numSuffix';

                  final newRecord = _InvoiceRecord(
                    invoiceNum,
                    company,
                    event.isNotEmpty ? event : 'Corporate Banquet',
                    amount,
                    issueStr,
                    dueStr,
                    selectedStatus,
                    guests: guests,
                    paymentTerms: selectedTerms,
                    bookingId: selectedReservation?.id,
                  );

                  Navigator.pop(dialogCtx, newRecord);
                },
              ),
            ],
          );
        },
      ),
    );

    if (created != null && mounted) {
      setState(() {
        _createdInvoices.insert(0, created);
      });
      showAppMessage(context, 'Invoice ${created.number} generated successfully!');
    }
  }

  static String _monthName(int month) => const [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ][month.clamp(1, 12)];

  @override
  Widget build(BuildContext context) {
    final restaurant = context.watch<RestaurantOperationsProvider>();
    final allInvoices = _buildLiveInvoices(restaurant);

    const filters = <String>[
      'All',
      'Draft',
      'Sent',
      'Paid',
      'Overdue',
      'Cancelled'
    ];
    final visible = _selected == 0
        ? allInvoices
        : allInvoices
            .where((invoice) => invoice.status == filters[_selected])
            .toList(growable: false);

    return _CommonScaffold(
      title: 'Invoices',
      subtitle: 'Corporate booking invoices and payment terms',
      onRootSelected: widget.onRootSelected,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Corporate Invoices',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
              ),
              FilledButton.icon(
                onPressed: () =>
                    _openGenerateInvoiceDialog(context, restaurant),
                icon: const Icon(Icons.add_rounded, size: 15),
                label: const Text('Generate', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _HorizontalFilters(
            labels: filters,
            selected: _selected,
            onSelected: (index) => setState(() => _selected = index),
          ),
          const SizedBox(height: 12),
          if (restaurant.loading && allInvoices.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: CircularProgressIndicator(),
              ),
            )
          else if (visible.isEmpty)
            SurfaceCard(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.receipt_long_outlined,
                          size: 36, color: AppColors.body),
                      const SizedBox(height: 8),
                      Text(
                        _selected == 0
                            ? 'No corporate invoices found.'
                            : 'No ${filters[_selected]} corporate invoices found.',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Generate corporate billing, banquet invoices, and track payment terms.',
                        style: TextStyle(fontSize: 11, color: AppColors.body),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () =>
                            _openGenerateInvoiceDialog(context, restaurant),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Generate Corporate Invoice'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ...visible.map(
              (invoice) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(invoice.number,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink)),
                                const SizedBox(height: 2),
                                Text('${invoice.company} · ${invoice.event}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.body)),
                              ],
                            ),
                          ),
                          Text('₹${invoice.amount}',
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink)),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Issued ${invoice.issueDate} · Due ${invoice.dueDate} (${invoice.paymentTerms})',
                              style: const TextStyle(
                                  fontSize: 9, color: AppColors.body),
                            ),
                          ),
                          StatusPill(
                            label: invoice.status,
                            color: _statusColor(invoice.status),
                            background: _statusColor(invoice.status)
                                .withValues(alpha: .10),
                          ),
                        ],
                      ),
                      const Divider(height: 18),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (invoice.status != 'Paid')
                            TextButton.icon(
                              onPressed: () => _markAsPaid(invoice),
                              icon: const Icon(Icons.check_circle_outline_rounded,
                                  size: 15, color: AppColors.success),
                              label: const Text('Mark Paid',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.success)),
                            ),
                          if (invoice.status == 'Draft')
                            TextButton.icon(
                              onPressed: () => _sendInvoice(invoice),
                              icon: const Icon(Icons.send_outlined, size: 15),
                              label: const Text('Send',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ),
                          TextButton.icon(
                            onPressed: () => _downloadOrPrintInvoice(
                                context, invoice,
                                isPrint: false),
                            icon: const Icon(Icons.download_outlined, size: 15),
                            label: const Text('Download',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600)),
                          ),
                          TextButton.icon(
                            onPressed: () => _downloadOrPrintInvoice(
                                context, invoice,
                                isPrint: true),
                            icon: const Icon(Icons.print_outlined, size: 15),
                            label: const Text('Print',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
 int _selected=0;List<_NotificationRecord> _items=[];bool _loading=true;String? _error;
 @override void didChangeDependencies(){super.didChangeDependencies();if(_loading&&_items.isEmpty)_load();}
 Future<void> _load()async{final token=context.read<OwnerSessionProvider>().token;if(token==null||token.isEmpty){setState((){_loading=false;_error='Owner session is not available.';});return;}setState((){_loading=true;_error=null;});try{final r=await Dio().get('${ApiConfig.baseUrl}/owner/notifications?page=0&size=100',options:Options(headers:{'Authorization':'Bearer $token'}));final content=r.data?['data']?['content'];final rows=content is List?content:const [];if(!mounted)return;setState((){_items=rows.whereType<Map>().map((x)=>_NotificationRecord('${x['id']??''}','${x['title']??''}','${x['message']??''}',_category('${x['notificationType']??''}'),x['read']==true)).toList();_loading=false;});}catch(e){if(mounted)setState((){_loading=false;_error='Unable to load notifications from backend.';});}}
 String _category(String type){if(type.contains('RESERVATION')||type.contains('BOOKING'))return 'Bookings';if(type.contains('ORDER')||type.contains('TAKEAWAY')||type.contains('DINITICKET'))return 'Orders';if(type.contains('PAYMENT')||type.contains('REFUND')||type.contains('SETTLEMENT'))return 'Payments';return 'All';}
 Future<void> _read(_NotificationRecord n)async{if(n.read)return;final token=context.read<OwnerSessionProvider>().token;try{await Dio().put('${ApiConfig.baseUrl}/owner/notifications/${n.id}/read',options:Options(headers:{'Authorization':'Bearer $token'}));final i=_items.indexOf(n);if(i>=0&&mounted)setState(()=>_items[i]=n.copyWith(read:true));OwnerNotificationService.instance.pollOnce();}catch(_){}}
 Future<void> _readAll()async{final token=context.read<OwnerSessionProvider>().token;try{await Dio().put('${ApiConfig.baseUrl}/owner/notifications/read-all',options:Options(headers:{'Authorization':'Bearer $token'}));if(mounted)setState(()=>_items=_items.map((e)=>e.copyWith(read:true)).toList());OwnerNotificationService.instance.pollOnce();}catch(_){}}
 @override Widget build(BuildContext context){const filters=['All','Unread','Bookings','Orders','Payments'];final visible=_items.where((x)=>_selected==0||(_selected==1&&!x.read)||x.category==filters[_selected]).toList();return _CommonScaffold(title:'Notifications',subtitle:'Live booking, order, payment and admin events',onRootSelected:widget.onRootSelected,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text('${_items.where((x)=>!x.read).length} unread',style:const TextStyle(fontSize:10,color:AppColors.body))),TextButton(onPressed:_readAll,child:const Text('Mark all read'))]),_HorizontalFilters(labels:filters,selected:_selected,onSelected:(i)=>setState(()=>_selected=i)),const SizedBox(height:12),if(_loading)const Center(child:CircularProgressIndicator())else if(_error!=null)Center(child:Column(children:[Text(_error!),TextButton(onPressed:_load,child:const Text('Retry'))]))else if(visible.isEmpty)const SurfaceCard(child:Center(child:Text('No notifications found.')))else ...visible.map((n)=>Padding(padding:const EdgeInsets.only(bottom:8),child:SurfaceCard(backgroundColor:n.read?Colors.white:AppColors.peachSoft,borderColor:n.read?AppColors.border:AppColors.peach,onTap:()=>_read(n),child:Row(children:[AppIconBadge(icon:n.category=='Bookings'?Icons.event_available_outlined:n.category=='Orders'?Icons.room_service_outlined:Icons.notifications_none_rounded,color:AppColors.primary),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(n.title,style:const TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:3),Text(n.message,style:const TextStyle(fontSize:11,color:AppColors.body))]))]))))]));}
}

class _CommonScaffold extends StatelessWidget {
  const _CommonScaffold({
    required this.title,
    required this.subtitle,
    required this.onRootSelected,
    required this.child,
  });

  final String title;
  final String subtitle;
  final ValueChanged<int> onRootSelected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DetailPageScaffold(
      currentIndex: 0,
      onRootSelected: onRootSelected,
      body: PageFrame(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeader(title: title, subtitle: subtitle, showBack: true),
            const EmptySpace(14),
            child,
          ],
        ),
      ),
    );
  }
}

class _HorizontalFilters extends StatelessWidget {
  const _HorizontalFilters({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) => ChoiceChip(
          selected: selected == index,
          showCheckmark: false,
          selectedColor: AppColors.peach,
          side: BorderSide(
              color: selected == index ? AppColors.primary : AppColors.border),
          label: Text(labels[index], style: const TextStyle(fontSize: 9.5)),
          onSelected: (_) => onSelected(index),
        ),
      ),
    );
  }
}

class _MetricsWrap extends StatelessWidget {
  const _MetricsWrap({required this.metrics});

  final List<_Metric> metrics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 330 ? 2 : 4;
        final width = (constraints.maxWidth - (columns - 1) * 7) / columns;
        return Wrap(
          spacing: 7,
          runSpacing: 7,
          children: metrics
              .map(
                (metric) => SizedBox(
                  width: width,
                  height: 88,
                  child: MetricCard(
                    icon: metric.icon,
                    label: metric.label,
                    value: metric.value,
                    color: metric.color,
                  ),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _CustomerRecord {
  const _CustomerRecord(this.name, this.type, this.phone, this.history);
  final String name;
  final String type;
  final String phone;
  final String history;
}

class _PaymentRecord {
  const _PaymentRecord(this.id, this.name, this.source, this.amount, this.status);
  final String id;
  final String name;
  final String source;
  final int amount;
  final String status;
}

class _InvoiceRecord {
  const _InvoiceRecord(
    this.number,
    this.company,
    this.event,
    this.amount,
    this.issueDate,
    this.dueDate,
    this.status, {
    this.guests = 10,
    this.paymentTerms = 'Net 15',
    this.notes = '',
    this.bookingId,
  });

  final String number;
  final String company;
  final String event;
  final int amount;
  final String issueDate;
  final String dueDate;
  final String status;
  final int guests;
  final String paymentTerms;
  final String notes;
  final String? bookingId;

  _InvoiceRecord copyWith({
    String? number,
    String? company,
    String? event,
    int? amount,
    String? issueDate,
    String? dueDate,
    String? status,
    int? guests,
    String? paymentTerms,
    String? notes,
    String? bookingId,
  }) {
    return _InvoiceRecord(
      number ?? this.number,
      company ?? this.company,
      event ?? this.event,
      amount ?? this.amount,
      issueDate ?? this.issueDate,
      dueDate ?? this.dueDate,
      status ?? this.status,
      guests: guests ?? this.guests,
      paymentTerms: paymentTerms ?? this.paymentTerms,
      notes: notes ?? this.notes,
      bookingId: bookingId ?? this.bookingId,
    );
  }
}

class _NotificationRecord {
  const _NotificationRecord(this.id, this.title, this.message, this.category, this.read);
  final String id;
  final String title;
  final String message;
  final String category;
  final bool read;

  _NotificationRecord copyWith({bool? read}) => _NotificationRecord(
        id,
        title,
        message,
        category,
        read ?? this.read,
      );
}

class _Metric {
  const _Metric(this.label, this.value, this.icon, this.color);
  final String label;
  final String value;
  final IconData icon;
  final Color color;
}

Color _statusColor(String status) => switch (status.toUpperCase()) {
      'SUCCESS' || 'PAID' => AppColors.success,
      'PENDING' || 'PARTIALLY_PAID' || 'DRAFT' || 'SENT' => AppColors.warning,
      'OVERDUE' || 'FAILED' || 'CANCELLED' => AppColors.danger,
      _ => AppColors.body,
    };

