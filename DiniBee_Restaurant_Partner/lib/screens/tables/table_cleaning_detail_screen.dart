import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/dine_in_sync_bridge.dart';
import '../../features/restaurant/state/restaurant_operations_provider.dart';
import '../../widgets/ui_components.dart';

class TableCleaningDetailScreen extends StatelessWidget {
  const TableCleaningDetailScreen({
    required this.tableId,
    this.customerName = 'Rahul',
    this.completedAtStr = '8:43 PM',
    super.key,
  });

  final String tableId;
  final String customerName;
  final String completedAtStr;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final syncBridge = DineInSyncBridge.instance;

    return Scaffold(
      backgroundColor: dark ? const Color(0xFF121318) : const Color(0xFFF7F7FA),
      appBar: AppBar(
        backgroundColor: dark ? const Color(0xFF1A1B22) : Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          'Table $tableId',
          style: const TextStyle(
            fontFamily: 'RestaurantSans',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  // Table Icon Illustration
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2028) : const Color(0xFFF0F1F5),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.table_restaurant_rounded,
                        size: 54,
                        color: dark ? Colors.white70 : const Color(0xFF333333),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Table Title
                  Text(
                    'Table $tableId',
                    style: TextStyle(
                      fontFamily: 'RestaurantSans',
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: dark ? Colors.white : const Color(0xFF1A1B22),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Status and Customer Info Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E1F28) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: dark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFECECF4),
                      ),
                    ),
                    child: Column(
                      children: [
                        // Status Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Status',
                              style: TextStyle(
                                fontFamily: 'RestaurantSans',
                                fontSize: 14.5,
                                color: dark ? Colors.white60 : const Color(0xFF616161),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3E0),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.cleaning_services_rounded, size: 14, color: Color(0xFFEF6C00)),
                                  SizedBox(width: 5),
                                  Text(
                                    'Cleaning',
                                    style: TextStyle(
                                      fontFamily: 'RestaurantSans',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFEF6C00),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Last Used By
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Last Used By',
                              style: TextStyle(
                                fontFamily: 'RestaurantSans',
                                fontSize: 14.5,
                                color: dark ? Colors.white60 : const Color(0xFF616161),
                              ),
                            ),
                            Text(
                              customerName,
                              style: TextStyle(
                                fontFamily: 'RestaurantSans',
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: dark ? Colors.white : const Color(0xFF1A1B22),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Completed At
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Completed At',
                              style: TextStyle(
                                fontFamily: 'RestaurantSans',
                                fontSize: 14.5,
                                color: dark ? Colors.white60 : const Color(0xFF616161),
                              ),
                            ),
                            Text(
                              completedAtStr,
                              style: TextStyle(
                                fontFamily: 'RestaurantSans',
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: dark ? Colors.white : const Color(0xFF1A1B22),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Button 1: Mark as Clean (Gold Filled)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        syncBridge.markTableCleaned(tableId);
                        context.read<RestaurantOperationsProvider>().markTableCleaned(tableId.replaceAll('T', ''));
                        showAppMessage(context, 'Table $tableId is now CLEANED and AVAILABLE!');
                        Navigator.maybePop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD49B00),
                        foregroundColor: const Color(0xFF1E1500),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'RestaurantSans',
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      child: const Text('Mark as Clean'),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Button 2: View History (Outlined)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () {
                        _showTableHistorySheet(context);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: dark ? Colors.white : const Color(0xFF212121),
                        side: BorderSide(
                          color: dark ? Colors.white24 : const Color(0xFFCCCCCC),
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'RestaurantSans',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      child: const Text('View History'),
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

  void _showTableHistorySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Table $tableId History', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              ListTile(
                dense: true,
                title: Text('$customerName (2 Guests)', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Session Ended at $completedAtStr · Bill: ₹860'),
                trailing: const Text('COMPLETED', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
              ),
              const ListTile(
                dense: true,
                title: Text('Priya Sharma (3 Guests)', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Yesterday 2:15 PM · Bill: ₹1,240'),
                trailing: Text('COMPLETED', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );
      },
    );
  }
}
