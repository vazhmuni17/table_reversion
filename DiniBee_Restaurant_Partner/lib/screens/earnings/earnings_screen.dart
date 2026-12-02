import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../features/finance/state/finance_provider.dart';
import '../../features/reports/state/report_provider.dart';
import '../../widgets/charts.dart';
import '../../widgets/owner_navigation.dart';
import '../../widgets/ui_components.dart';

class EarningsScreen extends StatelessWidget {
  const EarningsScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    final finance = context.watch<FinanceProvider>();
    final report = context.watch<ReportProvider>();

    if (session.isAuthenticated && session.hasRestaurant) {
      finance.updateContext(session.token!, session.session!.restaurantId);
      report.updateContext(session.token!, session.session!.restaurantId);
      if (!finance.isLoading && finance.payments.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            context.read<FinanceProvider>().loadFinanceData();
          }
        });
      }
      if (!report.isLoading && report.dailySales.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            context.read<ReportProvider>().loadReports();
          }
        });
      }
    }

    final totalEarnings = report.dailySales.fold(0.0, (sum, e) => sum + ((e['net_sales'] as num?)?.toDouble() ?? 0.0));
    final grossSales = report.dailySales.fold(0.0, (sum, e) => sum + ((e['gross_sales'] as num?)?.toDouble() ?? 0.0));
    final orders = report.dailySales.fold(0, (sum, e) => sum + ((e['order_count'] as num?)?.toInt() ?? 0));
    final averageOrder = orders > 0 ? (grossSales / orders) : 0.0;

    return DetailPageScaffold(
      currentIndex: 0,
      onRootSelected: onRootSelected,
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeader(
              title: 'Earnings',
              subtitle: 'Track your revenue and payouts',
              showBack: true,
              actions: [
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.calendar_today_outlined, size: 14),
                  label: const Text('This Month  ⌄', style: TextStyle(fontSize: 10)),
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.ink, side: const BorderSide(color: AppColors.border), visualDensity: VisualDensity.compact),
                ),
              ],
            ),
            const EmptySpace(15),
            SurfaceCard(
              backgroundColor: AppColors.peachSoft,
              borderColor: AppColors.peach,
              padding: const EdgeInsets.fromLTRB(16, 13, 8, 13),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Earnings (Period)', style: TextStyle(fontSize: 11, color: AppColors.body)),
                        const SizedBox(height: 6),
                        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('₹${totalEarnings.toStringAsFixed(2)}', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w700, color: AppColors.ink))),
                        const SizedBox(height: 5),
                        const Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            StatusPill(label: 'Live', color: AppColors.success, background: AppColors.successSoft),
                            Text('from active reporting', style: TextStyle(fontSize: 9, color: AppColors.body)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Image(image: AssetImage('assets/images/earnings_wallet.png'), width: 125, fit: BoxFit.contain),
                ],
              ),
            ),
            const EmptySpace(11),
            Row(
              children: [
                Expanded(child: MetricCard(icon: Icons.savings_outlined, label: 'Net Earnings', value: '₹${totalEarnings.toStringAsFixed(0)}', caption: '-', color: AppColors.success)),
                const SizedBox(width: 8),
                Expanded(child: MetricCard(icon: Icons.receipt_long_outlined, label: 'Gross Sales', value: '₹${grossSales.toStringAsFixed(0)}', caption: '-', color: AppColors.info)),
                const SizedBox(width: 8),
                Expanded(child: MetricCard(icon: Icons.pie_chart_outline_rounded, label: 'Orders', value: '$orders', caption: '-', color: AppColors.purple)),
                const SizedBox(width: 8),
                Expanded(child: MetricCard(icon: Icons.account_balance_wallet_outlined, label: 'Average Order Value', value: '₹${averageOrder.toStringAsFixed(2)}', caption: '-', color: AppColors.primary)),
              ],
            ),
            const EmptySpace(11),
            SurfaceCard(
              child: Column(
                children: [
                  SectionHeader(title: 'Earnings Overview', action: 'View Report', onAction: () => showAppMessage(context, 'Monthly earnings report opened.')),
                  if (report.isLoading)
                    const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())
                  else if (report.dailySales.isNotEmpty)
                    LineChart(
                      values: report.dailySales.map((e) => (e['net_sales'] as num?)?.toDouble() ?? 0.0).toList(),
                      labels: report.dailySales.map((e) => e['period'].toString().substring(5, 10)).toList(),
                      color: AppColors.primary,
                      height: 178,
                      highlightIndex: report.dailySales.length - 1,
                    )
                  else
                    const Padding(padding: EdgeInsets.all(20), child: Text('No earnings data available for chart')),
                ],
              ),
            ),
            const EmptySpace(11),
            SurfaceCard(
              child: Row(
                children: [
                  const AppIconBadge(icon: Icons.account_balance_outlined, color: AppColors.success, size: 46, iconSize: 24),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Payout Summary', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        SizedBox(height: 5),
                        Text('Next Payout', style: TextStyle(fontSize: 9, color: AppColors.body)),
                        Text('₹1,18,600.00', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        Text('Expected on 28 May 2025', style: TextStyle(fontSize: 9, color: AppColors.body)),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => showAppMessage(context, 'Payout history opened.'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Payout History', style: TextStyle(fontSize: 9)),
                  ),
                ],
              ),
            ),
            const EmptySpace(11),
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(13, 10, 8, 5),
                    child: SectionHeader(title: 'Recent Transactions', action: 'View All', onAction: () => showAppMessage(context, 'All transactions opened.')),
                  ),
                  if (finance.isLoading)
                    const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())
                  else if (finance.payments.isEmpty)
                    const Padding(padding: EdgeInsets.all(20), child: Text('No transactions yet'))
                  else
                    ...finance.payments.take(4).map((p) => Column(
                      children: [
                        _Transaction(
                          icon: p['status']?.toString().toUpperCase() == 'REFUNDED' ? Icons.money_off_csred_outlined : Icons.savings_outlined, 
                          title: 'Payment ${p['id']?.toString().substring(0, 8)}', 
                          date: p['createdAt']?.toString() ?? 'N/A', 
                          amount: '₹${p['amount']}', 
                          status: p['status']?.toString() ?? 'Unknown', 
                          positive: p['status']?.toString().toUpperCase() != 'REFUNDED'
                        ),
                        const Divider(),
                      ],
                    )),
                ],
              ),
            ),
            const EmptySpace(11),
            const SurfaceCard(
              backgroundColor: AppColors.peachSoft,
              borderColor: AppColors.peach,
              child: Row(
                children: [
                  AppIconBadge(icon: Icons.info_outline_rounded, color: AppColors.primary),
                  SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Note', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ink)), Text('Earnings will be updated within 24 hours after order completion.', style: TextStyle(fontSize: 9, color: AppColors.body))])),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Transaction extends StatelessWidget {
  const _Transaction({required this.icon, required this.title, required this.date, required this.amount, required this.status, required this.positive});

  final IconData icon;
  final String title;
  final String date;
  final String amount;
  final String status;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final color = positive ? AppColors.success : AppColors.danger;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          AppIconBadge(icon: icon, color: color, size: 35, iconSize: 17),
          const SizedBox(width: 9),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.ink)), Text(date, style: const TextStyle(fontSize: 8, color: AppColors.body))])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(amount, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)), const SizedBox(height: 3), StatusPill(label: status, color: color, background: positive ? AppColors.successSoft : AppColors.dangerSoft)]),
        ],
      ),
    );
  }
}
