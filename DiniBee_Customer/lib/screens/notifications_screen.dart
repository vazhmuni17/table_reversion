import 'package:flutter/material.dart';
import '../core/app_routes.dart';
import '../core/app_theme.dart';
import '../data/repositories/notification_repository.dart';
import '../widgets/common_widgets.dart';
import '../core/app_notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationRepository _repository = NotificationRepository();
  List<AppNotification> _notifications = [];
  bool _loading = true;
  String? _error;
  String _activeFilter = 'All';

  final List<String> _filters = const [
    'All',
    'Unread',
    'Bookings',
    'Orders',
    'Promos',
    'Payments',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final items = await _repository.getNotifications();
      if (!mounted) return;
      setState(() {
        _notifications = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load notifications. Please try again.';
        _loading = false;
      });
    }
  }

  Future<void> _markRead(AppNotification item) async {
    if (item.read) return;
    final index = _notifications.indexWhere((n) => n.id == item.id);
    if (index >= 0) {
      setState(() {
        _notifications[index] = item.copyWith(read: true);
      });
    }
    await _repository.markAsRead(item.id);
    CustomerNotificationService.instance.pollOnce();
  }

  Future<void> _markAllRead() async {
    setState(() {
      _notifications = _notifications.map((n) => n.copyWith(read: true)).toList();
    });
    final success = await _repository.markAllAsRead();
    CustomerNotificationService.instance.pollOnce();
    if (!mounted) return;
    if (success) {
      showBookEatMessage(context, 'All notifications marked as read.');
    }
  }

  void _handleNotificationTap(AppNotification item) {
    _markRead(item);

    // Show details or deep link
    final refType = item.referenceType?.toUpperCase() ?? '';
    final type = item.type.toUpperCase();

    if (type == 'RESERVATION_COMPLETED' || type.contains('DINING_COMPLETED') || item.title.toLowerCase().contains('dining completed')) {
      _showDetailBottomSheet(item, actionLabel: 'Rate & Review', onAction: () {
        Navigator.pop(context);
        Navigator.pushNamed(context, AppRoutes.rateReview, arguments: {
          'bookingId': item.referenceId,
        });
      });
    } else if (refType.contains('RESERVATION') || type.contains('RESERVATION')) {
      _showDetailBottomSheet(item, actionLabel: 'View Bookings', onAction: () {
        Navigator.pop(context);
        Navigator.pushNamed(context, AppRoutes.myBookings);
      });
    } else if (refType.contains('DINITICKET') || type.contains('DINITICKET')) {
      _showDetailBottomSheet(item, actionLabel: 'View DineTicket', onAction: () {
        Navigator.pop(context);
        Navigator.pushNamed(context, AppRoutes.dineTicket);
      });
    } else if (refType.contains('ORDER') || type.contains('ORDER') || type.contains('TAKEAWAY')) {
      _showDetailBottomSheet(item, actionLabel: 'View Orders', onAction: () {
        Navigator.pop(context);
        Navigator.pushNamed(context, AppRoutes.takeawayOrderStatus);
      });
    } else if (type.contains('PROMO') || type.contains('OFFER')) {
      _showDetailBottomSheet(item, actionLabel: 'View Offers', onAction: () {
        Navigator.pop(context);
        Navigator.pushNamed(context, AppRoutes.offers);
      });
    } else {
      _showDetailBottomSheet(item);
    }
  }

  void _showDetailBottomSheet(AppNotification item, {String? actionLabel, VoidCallback? onAction}) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final dark = Theme.of(ctx).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: item.iconColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(item.icon, color: item.iconColor, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.timeAgo,
                          style: TextStyle(
                            fontSize: 12,
                            color: dark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: dark ? AppColors.darkSurface : const Color(0xFFF9F9FB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: dark ? Colors.white12 : AppColors.warmGrayBorder,
                  ),
                ),
                child: Text(
                  item.message,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: dark ? Colors.white70 : const Color(0xFF374151),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onAction,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: const Color(0xFF201700),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: Text(
                          actionLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  List<AppNotification> get _filteredNotifications {
    switch (_activeFilter) {
      case 'Unread':
        return _notifications.where((n) => !n.read).toList();
      case 'Bookings':
        return _notifications.where((n) => n.category == 'Bookings').toList();
      case 'Orders':
        return _notifications.where((n) => n.category == 'Orders').toList();
      case 'Promos':
        return _notifications.where((n) => n.category == 'Promos').toList();
      case 'Payments':
        return _notifications.where((n) => n.category == 'Payments').toList();
      default:
        return _notifications;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final unreadCount = _notifications.where((n) => !n.read).length;
    final visibleList = _filteredNotifications;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Notifications',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              if (unreadCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.goldDeep,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$unreadCount',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (unreadCount > 0)
            Tooltip(
              message: 'Mark all read',
              child: TextButton.icon(
                onPressed: _markAllRead,
                icon: const Icon(Icons.done_all_rounded, size: 16),
                label: const Text('Read all', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 36),
                  foregroundColor: AppColors.goldDeep,
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final isSelected = _activeFilter == filter;
                int? count;
                if (filter == 'Unread') {
                  count = unreadCount;
                }

                return FilterChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(filter),
                      if (count != null && count > 0) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : AppColors.goldDeep,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? const Color(0xFF201700) : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.gold,
                  checkmarkColor: const Color(0xFF201700),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? const Color(0xFF201700) : null,
                  ),
                  onSelected: (val) {
                    setState(() => _activeFilter = filter);
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),

          // Content
          Expanded(
            child: _loading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(strokeWidth: 2.5),
                        SizedBox(height: 16),
                        Text('Checking latest updates…', style: TextStyle(fontSize: 13, color: Colors.grey)),
                      ],
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.grey),
                              const SizedBox(height: 12),
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _load,
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                                child: const Text('Try Again', style: TextStyle(color: Color(0xFF201700))),
                              ),
                            ],
                          ),
                        ),
                      )
                    : visibleList.isEmpty
                        ? RefreshIndicator(
                            onRefresh: _load,
                            child: ListView(
                              padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 24),
                              children: [
                                Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(24),
                                        decoration: BoxDecoration(
                                          color: AppColors.gold.withValues(alpha: 0.15),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.notifications_none_rounded,
                                          size: 54,
                                          color: AppColors.goldDeep,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      Text(
                                        _activeFilter == 'All'
                                            ? 'No notifications yet'
                                            : 'No $_activeFilter notifications',
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Updates from restaurants, order statuses and exclusive offers will appear right here.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(fontSize: 13, color: Colors.grey),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              itemCount: visibleList.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = visibleList[index];
                                return _NotificationCard(
                                  item: item,
                                  onTap: () => _handleNotificationTap(item),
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

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.onTap,
  });

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isUnread = !item.read;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isUnread
                ? (dark ? const Color(0xFF1E1A12) : const Color(0xFFFFFBF2))
                : (dark ? AppColors.darkSurface : Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isUnread
                  ? AppColors.goldDeep.withValues(alpha: 0.5)
                  : (dark ? Colors.white12 : AppColors.warmGrayBorder),
              width: isUnread ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isUnread ? 0.05 : 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon Badge
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: item.iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: item.iconColor, size: 22),
              ),
              const SizedBox(width: 12),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isUnread ? FontWeight.w800 : FontWeight.w600,
                              color: isUnread ? null : (dark ? Colors.white70 : Colors.black87),
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.goldDeep,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: dark ? Colors.white60 : const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: (dark ? Colors.white10 : Colors.grey.shade100),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.category,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: dark ? Colors.white60 : Colors.black54,
                            ),
                          ),
                        ),
                        Text(
                          item.timeAgo,
                          style: TextStyle(
                            fontSize: 11,
                            color: dark ? Colors.white38 : Colors.grey.shade500,
                          ),
                        ),
                      ],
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
