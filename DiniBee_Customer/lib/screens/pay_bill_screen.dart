import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../core/api_client.dart';
import '../core/payment/razorpay_checkout.dart';

/// Live Pay Bill flow; amount is not charged until the restaurant approves it.
class PayBillScreen extends StatefulWidget {
  const PayBillScreen({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
    this.initialAmount,
    this.initialGuests,
    this.bookingId,
  });

  final String restaurantId;
  final String restaurantName;
  final double? initialAmount;
  final int? initialGuests;
  final String? bookingId;

  @override State<PayBillScreen> createState() => _PayBillScreenState();
}

class _PayBillScreenState extends State<PayBillScreen> {
  final _amount = TextEditingController();
  final _billNo = TextEditingController();
  bool _busy = false;
  bool _splitSelected = false;
  int _participants = 2;
  bool _isAmountFixed = false;
  String? _error;
  List<Map<String, dynamic>> _bills = [];
  String? _paying;
  List<Map<String, dynamic>> _offers = [];
  String? _selectedOfferId;
  String? _selectedOfferTitle;

  final _gold = const Color(0xFFE4B329);

  double get _totalBillAmount {
    final entered = double.tryParse(_amount.text.trim());
    if (entered != null && entered > 0) return entered;
    if (widget.initialAmount != null && widget.initialAmount! > 0) return widget.initialAmount!;
    return 0.0;
  }

  double get _splitAmountPerGuest {
    final total = _totalBillAmount;
    if (total <= 0 || _participants <= 0) return 0.0;
    return total / _participants;
  }

  Future<void> _loadOffers() async {
    final entered = _splitSelected ? _splitAmountPerGuest : _totalBillAmount;
    if (entered <= 0) return;
    try {
      final r = await ApiClient().dio.get('/customer/pay-bill-offers', queryParameters: {
        'restaurantId': widget.restaurantId,
        'amountPaise': (entered * 100).round(),
      });
      if (mounted) {
        setState(() {
          _offers = (r.data as List).map(_map).toList();
          _selectedOfferId = null;
          _selectedOfferTitle = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
  }

  Future<void> _receipt(Map<String, dynamic> bill) async {
    try {
      await ApiClient().dio.get('/customer/pay-bills/${bill['id']}/receipt');
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('DiniBee Digital Receipt'),
          content: SelectableText(
            'Bill: ${bill['bill_number']}\nAmount: ₹${((bill['amount_paise'] as num) / 100).toStringAsFixed(2)}\nStatus: PAID\nReceipt verified by DiniBee backend.',
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close'))],
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialAmount != null && widget.initialAmount! > 0) {
      _isAmountFixed = true;
      final amt = widget.initialAmount!;
      _amount.text = (amt == amt.roundToDouble()) ? amt.toInt().toString() : amt.toStringAsFixed(2);
    }
    if (widget.bookingId != null && widget.bookingId!.trim().isNotEmpty) {
      final clean = widget.bookingId!.trim();
      final shortId = clean.length > 8 ? clean.substring(0, 8).toUpperCase() : clean.toUpperCase();
      _billNo.text = 'BOOK-$shortId';
    }
    if (widget.initialGuests != null && widget.initialGuests! >= 2) {
      _participants = widget.initialGuests!;
    } else {
      _participants = 2;
    }
    _amount.addListener(() {
      if (mounted) setState(() {});
    });
    _refresh();
    if (_isAmountFixed) {
      _loadOffers();
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _billNo.dispose();
    super.dispose();
  }

  Map<String, dynamic> _map(dynamic x) => Map<String, dynamic>.from(x as Map);

  String _message(Object error) {
    if (error is DioException) {
      if (error.response?.statusCode == 404) {
        return 'Pay Bill is not available on the live server yet. Deploy the matching Pay Bill backend version first.';
      }
      if (error.response?.statusCode == 401) return 'Your session expired. Please sign in again.';
      if (error.response?.statusCode == 403) return 'Your account is not authorized for this bill.';
      final data = error.response?.data;
      if (data is Map) {
        final message = data['message'] ?? data['detail'] ?? data['error'];
        if (message != null && message.toString().trim().isNotEmpty) return message.toString();
      }
      if (error.response?.statusCode != null) return 'Request failed (HTTP ${error.response?.statusCode}). Please try again.';
      return 'Unable to connect to the server. Check your internet connection.';
    }
    return 'Something went wrong. Please try again.';
  }

  Future<void> _refresh() async {
    try {
      final res = await ApiClient().dio.get('/customer/pay-bills');
      final payload = res.data;
      final value = payload is Map ? (payload['data'] ?? payload['items'] ?? []) : payload;
      if (!mounted) return;
      setState(() {
        _bills = (value as List).map(_map).where((b) => b['restaurant_id'].toString() == widget.restaurantId).toList();
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
  }

  Future<void> _manual() async {
    final rawAmount = double.tryParse(_amount.text.trim()) ?? widget.initialAmount ?? 0.0;
    final rawBillNumber = _billNo.text.trim();
    if (rawAmount <= 0 || !rawAmount.isFinite || rawAmount > 10000000 || rawBillNumber.isEmpty) {
      setState(() => _error = 'Enter a valid bill number and amount');
      return;
    }

    final double effectiveAmount = _splitSelected ? _splitAmountPerGuest : rawAmount;
    final int amountPaise = (effectiveAmount * 100).round();
    final String effectiveBillNo = _splitSelected
        ? (rawBillNumber.contains('-SPLIT') ? rawBillNumber : '$rawBillNumber-SPLIT-$_participants')
        : rawBillNumber;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final create = await ApiClient().dio.post('/customer/pay-bills/manual', data: {
        'restaurantId': widget.restaurantId,
        'billNumber': effectiveBillNo,
        'amountPaise': amountPaise,
      });
      final created = _map(create.data);
      if (_selectedOfferId != null) {
        await ApiClient().dio.put('/customer/pay-bills/${created['id']}/offer', data: {'offerId': _selectedOfferId});
      }
      if (mounted) {
        setState(() {
          _selectedOfferId = null;
          _selectedOfferTitle = null;
          _offers = [];
        });
      }
      if (!_isAmountFixed) {
        _amount.clear();
        _billNo.clear();
      }
      await _refresh();
      if (mounted) {
        final msg = _splitSelected
            ? 'Split share (₹${effectiveAmount.toStringAsFixed(2)} for 1 of $_participants guests) submitted for verification. Payment unlocks after restaurant approval.'
            : 'Bill submitted to restaurant for verification. Payment unlocks after approval.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pay(Map<String, dynamic> bill) async {
    if (_paying != null) return;
    final id = bill['id'].toString();
    setState(() {
      _paying = id;
      _error = null;
    });
    try {
      final response = await ApiClient().dio.post('/customer/pay-bills/$id/payment-order');
      final order = _map(response.data);
      final checkout = await openRazorpayCheckout(
        key: order['key'].toString(),
        orderId: order['orderId'].toString(),
        amount: (order['amountPaise'] as num).toDouble() / 100,
        description: 'DiniBee restaurant bill ${bill['bill_number']}',
      );
      await ApiClient().dio.post('/customer/pay-bills/$id/verify-payment', data: {
        'paymentId': checkout.paymentId,
        'signature': checkout.signature,
      });
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment verified successfully')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Payment not confirmed. Refresh bill status before retrying. ${_message(e)}');
      }
    } finally {
      if (mounted) setState(() => _paying = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final background = theme.scaffoldBackgroundColor;
    final foreground = theme.colorScheme.onSurface;
    final subtle = foreground.withValues(alpha: .62);
    final cardColor = theme.colorScheme.surface;
    final border = theme.dividerColor.withValues(alpha: .55);
    String format(dynamic p) => '₹${(((p as num?)?.toDouble() ?? 0) / 100).toStringAsFixed(2)}';

    InputDecoration inputStyle(
      String label, {
      Widget? suffixIcon,
      Widget? prefixIcon,
      String? helperText,
      bool isLocked = false,
    }) => InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: subtle),
      floatingLabelStyle: TextStyle(color: _gold),
      helperText: helperText,
      helperStyle: TextStyle(color: subtle, fontSize: 11),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isLocked
          ? (dark ? const Color(0xFF23252B) : const Color(0xFFF3F4F6))
          : (dark ? const Color(0xFF242424) : Colors.white),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: isLocked ? border.withValues(alpha: 0.3) : border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: isLocked ? border : _gold, width: 1.6),
      ),
    );

    final buttonStyle = FilledButton.styleFrom(
      backgroundColor: _gold,
      foregroundColor: Colors.black,
      padding: const EdgeInsets.symmetric(vertical: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(title: const Text('Pay Restaurant Bill')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              Text(widget.restaurantName, style: TextStyle(color: foreground, fontSize: 23, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('DiniBee secure dine-in payment', style: TextStyle(color: subtle)),
              const SizedBox(height: 24),
              Text('Restaurant Bills', style: TextStyle(color: foreground, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              if (_bills.isEmpty) Text('No bills yet. Enter your paper bill below.', style: TextStyle(color: subtle)),
              for (final bill in _bills)
                Card(
                  color: cardColor,
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Bill ${bill['bill_number']}', style: TextStyle(color: foreground, fontWeight: FontWeight.bold)),
                        Text(
                          format(bill['amount_paise']),
                          style: TextStyle(
                            color: dark ? _gold : const Color(0xFF9B7800),
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(bill['status'].toString().replaceAll('_', ' '), style: TextStyle(color: subtle)),
                        const SizedBox(height: 10),
                        if (bill['status'] == 'PAID')
                          TextButton.icon(
                            onPressed: () => _receipt(bill),
                            icon: const Icon(Icons.receipt_long),
                            label: const Text('View receipt'),
                          ),
                        if (bill['status'] == 'READY_TO_PAY' || bill['status'] == 'PAYMENT_PENDING')
                          FilledButton(
                            style: buttonStyle,
                            onPressed: _paying == null ? () => _pay(bill) : null,
                            child: Text(_paying == bill['id'] ? 'Processing...' : 'Pay ${format(bill['amount_paise'])}'),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 26),
              Text('Enter Paper Bill', style: TextStyle(color: foreground, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Restaurant approval is required before Razorpay payment.', style: TextStyle(color: subtle)),
              const SizedBox(height: 14),
              TextField(
                controller: _billNo,
                style: TextStyle(color: foreground),
                decoration: inputStyle(
                  'Restaurant bill number',
                  prefixIcon: const Icon(Icons.receipt_long_outlined, size: 20),
                  helperText: widget.bookingId != null ? 'Pre-filled with booking reference' : null,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amount,
                readOnly: _isAmountFixed,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(
                  color: foreground,
                  fontWeight: _isAmountFixed ? FontWeight.bold : FontWeight.normal,
                ),
                decoration: inputStyle(
                  'Bill amount ₹ (including taxes)',
                  prefixIcon: const Icon(Icons.currency_rupee, size: 20),
                  suffixIcon: _isAmountFixed
                      ? Tooltip(
                          message: 'Fixed order amount from booking',
                          child: Icon(Icons.lock_outline, size: 20, color: subtle),
                        )
                      : null,
                  helperText: _isAmountFixed ? 'Fixed amount from confirmed food order (uneditable)' : null,
                  isLocked: _isAmountFixed,
                ),
              ),
              const SizedBox(height: 16),
              Text('Payment type', style: TextStyle(color: foreground, fontWeight: FontWeight.w700, fontSize: 17)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() => _splitSelected = false);
                        _loadOffers();
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: !_splitSelected ? _gold.withValues(alpha: 0.15) : null,
                        side: BorderSide(color: !_splitSelected ? _gold : border, width: !_splitSelected ? 1.8 : 1.0),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        'Pay Full Bill',
                        style: TextStyle(color: foreground, fontWeight: !_splitSelected ? FontWeight.bold : FontWeight.normal),
                      ),
                    ),
                  ),
                  /*
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _splitSelected = true;
                          if (_participants < 2) _participants = 2;
                        });
                        _loadOffers();
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _splitSelected ? _gold.withValues(alpha: 0.15) : null,
                        side: BorderSide(color: _splitSelected ? _gold : border, width: _splitSelected ? 1.8 : 1.0),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        'Split This Bill',
                        style: TextStyle(color: foreground, fontWeight: _splitSelected ? FontWeight.bold : FontWeight.normal),
                      ),
                    ),
                  ),
                  */
                ],
              ),
              if (_splitSelected) ...[
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF242424) : const Color(0xFFFFFDF5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _gold.withValues(alpha: 0.5), width: 1.2),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.groups_rounded, color: _gold, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            'Split Between Guests',
                            style: TextStyle(
                              color: foreground,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            decoration: BoxDecoration(
                              color: dark ? const Color(0xFF333333) : const Color(0xFFEEEEEE),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: _participants > 2
                                      ? () {
                                          setState(() => _participants--);
                                          _loadOffers();
                                        }
                                      : null,
                                  icon: const Icon(Icons.remove, size: 18),
                                  tooltip: 'Decrease guest count',
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  child: Text(
                                    '$_participants',
                                    style: TextStyle(color: foreground, fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: _participants < 20
                                      ? () {
                                          setState(() => _participants++);
                                          _loadOffers();
                                        }
                                      : null,
                                  icon: const Icon(Icons.add, size: 18),
                                  tooltip: 'Increase guest count',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(height: 1, color: border),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total Bill Amount:', style: TextStyle(color: subtle, fontSize: 13)),
                          Text(
                            '₹${_totalBillAmount.toStringAsFixed(2)}',
                            style: TextStyle(color: foreground, fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Guests Sharing Bill:', style: TextStyle(color: subtle, fontSize: 13)),
                          Text(
                            '$_participants guests',
                            style: TextStyle(color: foreground, fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _gold.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Each Guest Pays',
                                  style: TextStyle(
                                    color: dark ? Colors.white : Colors.black87,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  '(₹${_totalBillAmount.toStringAsFixed(0)} ÷ $_participants)',
                                  style: TextStyle(color: subtle, fontSize: 11),
                                ),
                              ],
                            ),
                            Text(
                              '₹${_splitAmountPerGuest.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: dark ? _gold : const Color(0xFF9B7800),
                                fontWeight: FontWeight.w900,
                                fontSize: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Your split share of ₹${_splitAmountPerGuest.toStringAsFixed(2)} will be submitted to the restaurant for verification. Once approved, you can pay your portion directly.',
                        style: TextStyle(color: subtle, fontSize: 11.5, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _loadOffers,
                icon: const Icon(Icons.local_offer_outlined),
                label: const Text('View eligible cashback and bank offers'),
              ),
              for (final offer in _offers)
                Card(
                  child: ListTile(
                    leading: Icon(Icons.sell_outlined, color: _gold),
                    title: Text(offer['title'].toString()),
                    subtitle: Text(
                      'Code: ${offer['code']} • ${offer['offer_type']}\n${offer['offer_type'] == 'CASHBACK' ? 'Cashback after successful verified payment; not an instant discount' : 'Bank/discount offer requires payment-method validation'}',
                    ),
                    isThreeLine: true,
                    trailing: OutlinedButton(
                      onPressed: offer['offer_type'] == 'CASHBACK'
                          ? () => setState(() {
                                if (_selectedOfferId == offer['id'].toString()) {
                                  _selectedOfferId = null;
                                  _selectedOfferTitle = null;
                                } else {
                                  _selectedOfferId = offer['id'].toString();
                                  _selectedOfferTitle = offer['title'].toString();
                                }
                              })
                          : null,
                      child: Text(
                        offer['offer_type'] != 'CASHBACK'
                            ? 'Unavailable'
                            : (_selectedOfferId == offer['id'].toString() ? 'Remove' : 'Apply'),
                      ),
                    ),
                  ),
                ),
              if (_selectedOfferId != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Selected: $_selectedOfferTitle. Eligibility will be rechecked by the backend when you submit your bill.',
                    style: TextStyle(color: foreground, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                style: buttonStyle,
                onPressed: _busy ||
                        (_splitSelected && _splitAmountPerGuest <= 0) ||
                        (!_splitSelected && _totalBillAmount <= 0)
                    ? null
                    : _manual,
                child: Text(
                  _busy
                      ? 'Submitting...'
                      : (_splitSelected
                          ? 'Request Split Verification (₹${_splitAmountPerGuest.toStringAsFixed(2)})'
                          : 'Request Full Bill Verification${_totalBillAmount > 0 ? " (₹${_totalBillAmount.toStringAsFixed(2)})" : ""}'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                ),
              const SizedBox(height: 20),
              Text(
                'The restaurant verifies manual bills. Razorpay payment status is confirmed by the backend.',
                style: TextStyle(color: subtle, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
