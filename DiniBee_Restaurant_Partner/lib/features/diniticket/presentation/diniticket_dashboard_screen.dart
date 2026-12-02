import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../widgets/ui_components.dart';
import '../models/diniticket_models.dart';
import '../state/diniticket_provider.dart';
import '../../session/state/owner_session_provider.dart';
import 'diniticket_management_screens.dart';
import 'diniticket_widgets.dart';

class DiniTicketDashboardScreen extends StatelessWidget {
  const DiniTicketDashboardScreen({required this.onRootSelected, super.key});

  final ValueChanged<int> onRootSelected;

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final queue = context.watch<DiniTicketProvider>();
    final session = context.watch<OwnerSessionProvider>();
    final waitingTokens = queue.waitingQueue;

    // The DiniTicket page is created inside an IndexedStack, often before the
    // persisted owner session has restored. Bind the provider here as soon as
    // the real token + restaurant are available so Menu/Queue/Pre-orders/
    // History never stay on the initial empty snapshot after login/refresh.
    if (session.isAuthenticated && session.hasRestaurant) {
      final token = session.token!;
      final restaurantId = session.session!.restaurantId;
      if (!queue.isContextFor(token, restaurantId)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            context.read<DiniTicketProvider>().updateContext(token, restaurantId);
          }
        });
      } else if (!queue.started) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) context.read<DiniTicketProvider>().ensureLoaded();
        });
      }
    }
    return PageFrame(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(
            title: 'DiniTicket',
            subtitle: 'Manage pre-bookings and live token queue',
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: () => context.read<DiniTicketProvider>().refresh(),
                icon: const Icon(Icons.refresh_rounded, size: 21),
              ),
              IconButton(
                tooltip: 'Search pre-orders',
                onPressed: () => _push(context, DiniTicketOrdersScreen(onRootSelected: onRootSelected)),
                icon: const Icon(Icons.search_rounded, size: 21),
              ),
              IconButton(
                tooltip: 'Filter / History',
                onPressed: () => _push(context, DiniTicketHistoryScreen(onRootSelected: onRootSelected)),
                icon: const Icon(Icons.tune_rounded, size: 21),
              ),
              IconButton(
                onPressed: () => _push(
                  context,
                  DiniTicketSettingsScreen(onRootSelected: onRootSelected),
                ),
                icon: const Icon(Icons.settings_outlined, size: 21),
                tooltip: 'DiniTicket settings',
              ),
            ],
          ),
          const EmptySpace(14),
          SurfaceCard(
            backgroundColor: queue.isLive ? const Color(0xFFFFFBEB) : AppColors.surface,
            borderColor: queue.isLive ? const Color(0xFFF2D37A) : AppColors.border,
            child: Row(
              children: [
                AppIconBadge(
                  icon: queue.isLive ? Icons.wifi_tethering_rounded : Icons.wifi_off_rounded,
                  color: queue.isLive ? const Color(0xFFB7791F) : AppColors.body,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        queue.isLive ? 'DiniTicket Status · LIVE' : 'DiniTicket Status · OFFLINE',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        queue.isLive
                            ? 'Customers can currently pre-book orders.'
                            : 'DiniTicket pre-booking is currently unavailable.',
                        style: const TextStyle(fontSize: 9.5, color: AppColors.body),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: queue.isLive,
                  onChanged: queue.setLive,
                  activeTrackColor: const Color(0xFFD6A727),
                ),
              ],
            ),
          ),
          const EmptySpace(12),
          SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                QueueSummaryCard(icon: Icons.confirmation_number_outlined, label: 'Current Token', value: queue.currentToken > 0 ? formatDiniTicketCode(queue.currentToken) : '—', color: const Color(0xFFB7791F)),
                const SizedBox(width: 7),
                QueueSummaryCard(icon: Icons.groups_outlined, label: 'Waiting', value: '${queue.waitingCount}', color: AppColors.warning),
                const SizedBox(width: 7),
                QueueSummaryCard(icon: Icons.timelapse_rounded, label: 'Average Wait', value: '${queue.settings.averagePreparationMinutes} min', color: AppColors.purple),
                const SizedBox(width: 7),
                QueueSummaryCard(icon: Icons.soup_kitchen_outlined, label: 'Preparing', value: '${queue.preparingCount}', color: AppColors.warning),
                const SizedBox(width: 7),
                QueueSummaryCard(icon: Icons.notifications_active_outlined, label: 'Ready', value: '${queue.readyCount}', color: AppColors.success),
                const SizedBox(width: 7),
                QueueSummaryCard(icon: Icons.task_alt_rounded, label: 'Completed Today', value: '${queue.completedTodayCount}', color: AppColors.success),
              ],
            ),
          ),
          const EmptySpace(12),
          SurfaceCard(
            padding: const EdgeInsets.all(16),
            backgroundColor: const Color(0xFFFFFCF1),
            borderColor: const Color(0xFFF1DC9D),
            child: Column(
              children: [
                const Text('NOW SERVING', style: TextStyle(fontSize: 9, letterSpacing: 1.2, color: Color(0xFF946C10), fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(queue.currentToken > 0 ? formatDiniTicketCode(queue.currentToken) : '—', style: const TextStyle(fontSize: 38, color: AppColors.ink, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'NEXT TOKENS',
                    style: TextStyle(fontSize: 8, letterSpacing: 1, color: AppColors.body, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 6),
                if (waitingTokens.isEmpty)
                  const Text('No waiting tokens', style: TextStyle(fontSize: 10, color: AppColors.body))
                else
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: waitingTokens.take(5).map((order) => Container(
                      width: 46,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: const Color(0xFFF1DC9D)),
                      ),
                      child: Text(
                        formatDiniTicketTokenNumber(order.tokenNumber),
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.ink),
                      ),
                    )).toList(),
                  ),
                const SizedBox(height: 9),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: queue.isLive && waitingTokens.isNotEmpty
                        ? () async {
                            final token = waitingTokens.first.tokenNumber;
                            await queue.serveNext();
                            if (context.mounted) showAppMessage(context, 'Token ${formatDiniTicketTokenNumber(token)} is now being served.');
                          }
                        : null,
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD6A727), foregroundColor: AppColors.ink),
                    icon: const Icon(Icons.campaign_outlined, size: 18),
                    label: Text(waitingTokens.isEmpty ? 'No Waiting Token' : 'Call Token ${formatDiniTicketTokenNumber(waitingTokens.first.tokenNumber)}'),
                  ),
                ),
              ],
            ),
          ),
          const EmptySpace(16),
          const SectionHeader(title: 'DiniTicket Management'),
          const SizedBox(height: 7),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 2.45,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              _QueueActionTile(
                icon: Icons.receipt_long_outlined,
                label: 'Pre-orders',
                caption: 'Review every token',
                onTap: () => _push(context, DiniTicketOrdersScreen(onRootSelected: onRootSelected)),
              ),
              _QueueActionTile(
                icon: Icons.format_list_numbered_rounded,
                label: 'Live Queue',
                caption: 'Serve and call',
                onTap: () => _push(context, DiniTicketLiveQueueScreen(onRootSelected: onRootSelected)),
              ),
              _QueueActionTile(
                icon: Icons.restaurant_menu_rounded,
                label: 'DiniTicket Menu',
                caption: 'Set item access',
                onTap: () => _push(context, DiniTicketMenuScreen(onRootSelected: onRootSelected)),
              ),
              _QueueActionTile(
                icon: Icons.history_rounded,
                label: 'History',
                caption: 'Completed and missed',
                onTap: () => _push(context, DiniTicketHistoryScreen(onRootSelected: onRootSelected)),
              ),
            ],
          ),
          const EmptySpace(16),
          SectionHeader(
            title: 'Active Pre-orders',
            action: 'View All',
            onAction: () => _push(context, DiniTicketOrdersScreen(onRootSelected: onRootSelected)),
          ),
          const SizedBox(height: 7),
          if (queue.loading)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else
            ...queue.activeOrders.take(3).map(
                  (order) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: DiniTicketOrderCard(
                      order: order,
                      onTap: () => _push(
                        context,
                        DiniTicketOrderDetailsScreen(orderId: order.id, onRootSelected: onRootSelected),
                      ),
                      onAction: () async {
                        if (order.status == DiniTicketOrderStatus.called && !order.verified) {
                          _push(
                            context,
                            DiniTicketVerificationScreen(orderId: order.id, onRootSelected: onRootSelected),
                          );
                          return;
                        }
                        final ok = await queue.advanceOrder(order.id);
                        if (!context.mounted) return;
                        showAppMessage(
                          context,
                          ok
                              ? '${order.id} moved to the next stage. Customer notification queued.'
                              : 'Status update failed. The latest server state was reloaded.',
                        );
                      },
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _QueueActionTile extends StatelessWidget {
  const _QueueActionTile({
    required this.icon,
    required this.label,
    required this.caption,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          AppIconBadge(icon: icon, color: const Color(0xFFB7791F), size: 34, iconSize: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink)),
                Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, color: AppColors.body)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
