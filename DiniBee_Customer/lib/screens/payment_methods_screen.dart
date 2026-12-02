import 'package:flutter/material.dart';

import '../data/repositories/payment_methods_repository.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  late Future<List<PaymentMethodOption>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = PaymentMethodsRepository().getOptions();
  }

  IconData _icon(String code) {
    switch (code) {
      case 'UPI':
        return Icons.qr_code_2_rounded;
      case 'CARD':
        return Icons.credit_card_rounded;
      case 'NET_BANKING':
        return Icons.account_balance_rounded;
      case 'COD':
        return Icons.payments_outlined;
      default:
        return Icons.payment_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment Methods')),
      body: FutureBuilder<List<PaymentMethodOption>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load payment methods.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => setState(_load),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          final methods = snapshot.data ?? const <PaymentMethodOption>[];
          if (methods.isEmpty) {
            return const Center(child: Text('No payment methods are available.'));
          }
          return RefreshIndicator(
            onRefresh: () async {
              setState(_load);
              await _future;
            },
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Available Payment Methods',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Online payments are processed securely through Razorpay. Cash availability depends on the restaurant/order.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 18),
                ...methods.map((method) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(child: Icon(_icon(method.code))),
                        title: Text(method.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(method.description),
                        trailing: method.enabled
                            ? const Icon(Icons.check_circle_rounded, color: Colors.green)
                            : const Chip(label: Text('Unavailable')),
                      ),
                    )),
                const SizedBox(height: 8),
                const Text(
                  'No full card number, CVV, bank password or UPI PIN is stored by DiniBee.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
