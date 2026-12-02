import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/app_theme.dart';
import '../../../../data/models.dart';
import '../../../../data/repositories/discovery_repository.dart';
import '../../../../data/repositories/receipt_repository.dart';
import '../../../../widgets/common_widgets.dart';

class BookingCompletedScreen extends StatefulWidget {
  const BookingCompletedScreen({super.key});
  @override State<BookingCompletedScreen> createState() => _BookingCompletedScreenState();
}

class _BookingCompletedScreenState extends State<BookingCompletedScreen> {
  Future<_ReceiptVm>? _future;
  String _id = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_future != null) return;
    final arg = ModalRoute.of(context)?.settings.arguments;
    _id = arg is String && arg.isNotEmpty
        ? arg
        : (BookingDraftState.instance.lastCreatedReservationId ?? '');
    _future = _load();
  }

  Future<_ReceiptVm> _load() async {
    if (_id.isEmpty) throw StateError('Reservation ID is missing. Open the receipt from My Bookings.');
    final live = await ReceiptRepository().load(_id);
    final restaurantId = live.reservation['restaurantId']?.toString() ?? '';
    final restaurant = restaurantId.isEmpty ? null : await DiscoveryRepository().getRestaurant(restaurantId);
    return _ReceiptVm(live, restaurant?.name ?? 'Restaurant');
  }

  Future<Uint8List> _pdf(_ReceiptVm vm) async {
    final doc = pw.Document();
    doc.addPage(pw.MultiPage(pageFormat: PdfPageFormat.a4, build: (_) => [
      pw.Text('DiniBee Receipt', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 8), pw.Text(vm.restaurantName), pw.Text('Reservation: $_id'),
      pw.Text('${vm.date}  ${vm.time}  |  ${vm.guests} guest(s)'), pw.SizedBox(height: 14),
      ...vm.items.map((e) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text('${e.name} x ${e.qty}'), pw.Text('INR ${e.amount.toStringAsFixed(2)}')])),
      pw.Divider(),
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text('Total', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)), pw.Text('INR ${vm.total.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))]),
      pw.SizedBox(height: 12), pw.Text('Generated from live DiniBee backend data.'),
    ]));
    return doc.save();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFF7F7FA),
      appBar: AppBar(title: const Text('Booking Receipt')),
      body: FutureBuilder<_ReceiptVm>(future: _future, builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.error_outline, size: 44), const SizedBox(height: 10), Text('${snap.error}', textAlign: TextAlign.center), const SizedBox(height: 12), OutlinedButton(onPressed: () { setState(() { _future = _load(); }); }, child: const Text('Retry'))])));
        final vm = snap.data!;
        return Column(children: [
          Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
            SurfaceCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [const Icon(Icons.restaurant_rounded, color: AppColors.goldDeep), const SizedBox(width: 10), Expanded(child: Text(vm.restaurantName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))), const Text('Completed', style: TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.w800))]),
              const Divider(height: 26), Text('Reservation ID: $_id'), const SizedBox(height: 6), Text('${vm.date} • ${vm.time} • ${vm.guests} Guest${vm.guests == 1 ? '' : 's'}'), if (vm.table.isNotEmpty) ...[const SizedBox(height: 6), Text('Table: ${vm.table}')],
            ])),
            const SizedBox(height: 12),
            SurfaceCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('BILL DETAILS', style: TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 12),
              if (vm.items.isEmpty) const Text('No food order items were recorded for this reservation.') else ...vm.items.map((e) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [Expanded(child: Text('${e.name} x ${e.qty}')), Text('₹${e.amount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700))]))),
              const Divider(), Row(children: [const Expanded(child: Text('Bill Total', style: TextStyle(fontWeight: FontWeight.w800))), Text('₹${vm.total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900))]),
            ])),
          ])),
          SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () async { final bytes = await _pdf(vm); await Printing.sharePdf(bytes: bytes, filename: 'DiniBee_Receipt_${_id.substring(0, _id.length < 8 ? _id.length : 8)}.pdf'); }, icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('View / Download Receipt'))),
            const SizedBox(width: 10), Expanded(child: ElevatedButton(onPressed: () => Navigator.pushNamed(context, AppRoutes.rateReview, arguments: {'bookingId': _id, 'restaurantName': vm.restaurantName}), child: const Text('Rate & Review'))),
          ]))),
        ]);
      }),
    );
  }
}

class _ReceiptItem { const _ReceiptItem(this.name, this.qty, this.amount); final String name; final int qty; final double amount; }
class _ReceiptVm {
  _ReceiptVm(this.live, this.restaurantName) {
    final r = live.reservation;
    date = (r['reservationDate'] ?? _date(r['startsAt'])).toString();
    time = (r['startTime'] ?? _time(r['startsAt'])).toString();
    guests = _int(r['guestCount']); table = (r['tableName'] ?? r['tableNumber'] ?? '').toString();
    for (final o in live.orders) {
      final rawItems = o['items'];
      if (rawItems is List) for (final raw in rawItems) if (raw is Map) {
        final qty = _int(raw['quantity']);
        final unit = _double(raw['unitPrice'] ?? raw['price']);
        items.add(_ReceiptItem((raw['itemName'] ?? raw['name'] ?? 'Item').toString(), qty, _double(raw['lineTotal'] ?? raw['total'] ?? (unit * qty))));
      }
      total += _double(o['total']);
    }
  }
  final LiveReceiptData live; final String restaurantName; late String date, time, table; late int guests; final items = <_ReceiptItem>[]; double total = 0;
  static int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
  static double _double(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
  static String _date(dynamic v) { final d=DateTime.tryParse('${v ?? ''}')?.toLocal(); return d==null?'': '${d.day.toString().padLeft(2,'0')}-${d.month.toString().padLeft(2,'0')}-${d.year}'; }
  static String _time(dynamic v) { final d=DateTime.tryParse('${v ?? ''}')?.toLocal(); if(d==null)return ''; final h=d.hour%12==0?12:d.hour%12; return '$h:${d.minute.toString().padLeft(2,'0')} ${d.hour>=12?'PM':'AM'}'; }
}
