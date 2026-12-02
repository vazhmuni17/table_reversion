import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'repositories/discovery_repository.dart';
import 'repositories/special_booking_repository.dart';

enum GroupGuestStatus { invited, joined, ordering, orderSubmitted }

enum GroupPaymentStatus { pending, paid }

class GroupGuestItem {
  GroupGuestItem({
    required this.id,
    required this.name,
    required this.price,
    required this.isVeg,
    this.quantity = 1,
  });

  final String id;
  final String name;
  final double price;
  final bool isVeg;
  int quantity;

  double get totalPrice => price * quantity;
}

class GroupGuestOrder {
  GroupGuestOrder({
    required this.guestId,
    required this.guestName,
    required this.items,
    this.status = GroupGuestStatus.ordering,
    this.paymentStatus = GroupPaymentStatus.pending,
    this.paidAmount = 0.0,
    this.isCoveredByHost = false,
  });

  final String guestId;
  final String guestName;
  final List<GroupGuestItem> items;
  GroupGuestStatus status;
  GroupPaymentStatus paymentStatus;
  double paidAmount;
  bool isCoveredByHost;

  double get totalAmount => items.fold(0, (sum, item) => sum + item.totalPrice);
}

class GroupBooking {
  GroupBooking({
    required this.id,
    required this.restaurantName,
    this.restaurantAddress = '',
    this.restaurantImage = '',
    required this.hostName,
    required this.hostPhone,
    required this.hostEmail,
    required this.date,
    required this.time,
    required this.guestCount,
    required this.seatingPreference,
    required this.tablePreference,
    this.specialRequests = '',
    this.preOrderFood = true,
    required this.inviteLink,
    required this.shortGroupCode,
    this.version = 0,
    this.paymentMode = 'SPLIT_EQUAL',
    this.totalBookingAmount = 0.0,
    this.isFullPaymentPaid = false,
  });

  final String id;
  final String restaurantName;
  final String restaurantAddress;
  final String restaurantImage;
  final String hostName;
  final String hostPhone;
  final String hostEmail;
  final String date;
  final String time;
  final int guestCount;
  final String seatingPreference;
  final String tablePreference;
  final String specialRequests;
  final bool preOrderFood;
  final String inviteLink;
  final String shortGroupCode;
  final int version;
  final String paymentMode;
  final double totalBookingAmount;
  final bool isFullPaymentPaid;
}

class GroupBookingState extends ChangeNotifier {
  static final GroupBookingState instance = GroupBookingState._internal();
  GroupBookingState._internal() {
    _initDefaultGroupBooking();
  }

  GroupBooking? activeBooking;
  final List<GroupGuestOrder> _guestOrders = <GroupGuestOrder>[];

  List<GroupGuestOrder> get guestOrders => List.unmodifiable(_guestOrders);

  String paymentMode = 'SPLIT_EQUAL'; // 'SPLIT_EQUAL' (Split Payment) or 'HOST_PAYS' (Full Payment by Creator)
  double totalBookingAmount = 0.0; // Live total calculated from backend or actual food orders
  bool isFullPaidByHost = false;
  bool _isLoadingBackend = false;

  bool get isLoadingBackend => _isLoadingBackend;

  int get totalGuestsCount => activeBooking?.guestCount ?? 4;
  int get guestsJoinedCount => _guestOrders.where((g) => g.status != GroupGuestStatus.invited).length;
  int get pendingGuestsCount {
    final count = totalGuestsCount - guestsJoinedCount;
    return count > 0 ? count : 0;
  }
  int get ordersSubmittedCount => _guestOrders.where((g) => g.status == GroupGuestStatus.orderSubmitted).length;

  double get groupGrandTotal {
    final itemsTotal = _guestOrders.fold(0.0, (sum, order) => sum + order.totalAmount);
    return itemsTotal > 0 ? itemsTotal : totalBookingAmount;
  }

  double get individualShareAmount => totalGuestsCount > 0 ? (groupGrandTotal / totalGuestsCount) : 0.0;

  static const _storagePrefix = 'dinibee_active_group_';

  Future<void> saveToStorage() async {
    try {
      final b = activeBooking;
      if (b == null) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('${_storagePrefix}id', b.id);
      await prefs.setString('${_storagePrefix}restaurantName', b.restaurantName);
      await prefs.setString('${_storagePrefix}restaurantAddress', b.restaurantAddress);
      await prefs.setString('${_storagePrefix}restaurantImage', b.restaurantImage);
      await prefs.setString('${_storagePrefix}hostName', b.hostName);
      await prefs.setString('${_storagePrefix}hostPhone', b.hostPhone);
      await prefs.setString('${_storagePrefix}hostEmail', b.hostEmail);
      await prefs.setString('${_storagePrefix}date', b.date);
      await prefs.setString('${_storagePrefix}time', b.time);
      await prefs.setInt('${_storagePrefix}guestCount', b.guestCount);
      await prefs.setString('${_storagePrefix}shortGroupCode', b.shortGroupCode);
      await prefs.setString('${_storagePrefix}inviteLink', b.inviteLink);
      await prefs.setString('${_storagePrefix}paymentMode', paymentMode);
    } catch (_) {}
  }

  Future<void> restoreFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('${_storagePrefix}id');
      if (id == null || id.isEmpty) return;

      final restName = prefs.getString('${_storagePrefix}restaurantName') ?? 'Restaurant';
      final restAddress = prefs.getString('${_storagePrefix}restaurantAddress') ?? '';
      final restImage = prefs.getString('${_storagePrefix}restaurantImage') ?? '';
      final host = prefs.getString('${_storagePrefix}hostName') ?? 'Host';
      final phone = prefs.getString('${_storagePrefix}hostPhone') ?? '';
      final email = prefs.getString('${_storagePrefix}hostEmail') ?? '';
      final date = prefs.getString('${_storagePrefix}date') ?? 'Today';
      final time = prefs.getString('${_storagePrefix}time') ?? '7:30 PM';
      final guests = prefs.getInt('${_storagePrefix}guestCount') ?? 4;
      final code = prefs.getString('${_storagePrefix}shortGroupCode') ?? 'GRP4';
      final link = prefs.getString('${_storagePrefix}inviteLink') ?? '';
      final pMode = prefs.getString('${_storagePrefix}paymentMode') ?? 'SPLIT_EQUAL';

      paymentMode = pMode;
      activeBooking = GroupBooking(
        id: id,
        restaurantName: restName,
        restaurantAddress: restAddress,
        restaurantImage: restImage,
        hostName: host,
        hostPhone: phone,
        hostEmail: email,
        date: date,
        time: time,
        guestCount: guests,
        seatingPreference: 'Standard',
        tablePreference: 'Table 1',
        inviteLink: link,
        shortGroupCode: code,
      );

      if (_guestOrders.isEmpty) {
        _guestOrders.add(GroupGuestOrder(
          guestId: 'host_1',
          guestName: host.contains('(Host)') ? host : '$host (Host)',
          items: <GroupGuestItem>[],
          status: GroupGuestStatus.joined,
          paymentStatus: GroupPaymentStatus.pending,
        ));
      }
      notifyListeners();
    } catch (_) {}
  }

  void restoreFromBookingSummary(dynamic summary) {
    if (summary == null) return;
    try {
      final id = (summary.id ?? '').toString();
      final restName = (summary.restaurant?.name ?? '').toString();
      final restAddress = (summary.restaurant?.address ?? summary.restaurant?.city ?? '').toString();
      final restImage = (summary.restaurant?.image ?? summary.restaurant?.coverImage ?? '').toString();
      final date = (summary.date ?? 'Today').toString();
      final time = (summary.time ?? '7:30 PM').toString();
      final guests = summary.guests is int ? summary.guests as int : 4;
      final host = activeBooking?.hostName.isNotEmpty == true ? activeBooking!.hostName : 'Host';

      activeBooking = GroupBooking(
        id: id,
        restaurantName: restName.isNotEmpty ? restName : 'Restaurant',
        restaurantAddress: restAddress,
        restaurantImage: restImage,
        hostName: host,
        hostPhone: activeBooking?.hostPhone ?? '',
        hostEmail: activeBooking?.hostEmail ?? '',
        date: date,
        time: time,
        guestCount: guests,
        seatingPreference: 'Standard',
        tablePreference: summary.table?.toString() ?? 'Table 1',
        inviteLink: activeBooking?.inviteLink ?? '',
        shortGroupCode: activeBooking?.shortGroupCode.isNotEmpty == true ? activeBooking!.shortGroupCode : 'GRP4',
      );

      if (_guestOrders.isEmpty) {
        _guestOrders.add(GroupGuestOrder(
          guestId: 'host_1',
          guestName: host.contains('(Host)') ? host : '$host (Host)',
          items: <GroupGuestItem>[],
          status: GroupGuestStatus.joined,
          paymentStatus: GroupPaymentStatus.pending,
        ));
      }
      notifyListeners();
      saveToStorage();
    } catch (_) {}
  }

  void _initDefaultGroupBooking() {
    activeBooking = null;
    _guestOrders.clear();
    paymentMode = 'SPLIT_EQUAL';
    totalBookingAmount = 0.0;
    isFullPaidByHost = false;
  }

  /// Synchronizes live group booking details, joined members, and food orders directly from backend APIs.
  Future<void> syncFromBackend(String groupId) async {
    if (groupId.trim().isEmpty) return;
    _isLoadingBackend = true;
    notifyListeners();

    try {
      final repo = SpecialBookingRepository();
      final groupData = await repo.getGroupBooking(groupId);
      if (groupData.isNotEmpty) {
        final reservation = groupData['reservation'] is Map ? groupData['reservation'] as Map : null;
        final memberLimit = (groupData['memberLimit'] as num?)?.toInt() ?? 4;
        final backendPaymentMode = groupData['paymentMode']?.toString() ?? 'SPLIT_EQUAL';

        String dateStr = 'Today';
        String timeStr = '7:30 PM';
        String restName = activeBooking?.restaurantName ?? '';
        String restAddress = activeBooking?.restaurantAddress ?? '';
        String restImage = activeBooking?.restaurantImage ?? '';
        String host = activeBooking?.hostName ?? 'Host';

        if (BookingDraftState.instance.restaurant != null) {
          final r = BookingDraftState.instance.restaurant!;
          if (restName.isEmpty) restName = r.name;
          if (restAddress.isEmpty) restAddress = r.address.isNotEmpty ? r.address : r.city;
          if (restImage.isEmpty) restImage = r.image.isNotEmpty ? r.image : r.coverImage;
        }

        if (reservation != null) {
          dateStr = reservation['reservationDate']?.toString() ?? 'Today';
          timeStr = reservation['startTime']?.toString() ?? '7:30 PM';
          if (reservation['customerName'] != null) {
            host = reservation['customerName'].toString();
          }
          final restaurantId = reservation['restaurantId']?.toString();
          if (restaurantId != null && restaurantId.isNotEmpty && (restName.isEmpty || restImage.isEmpty)) {
            try {
              final r = await DiscoveryRepository().getRestaurant(restaurantId);
              if (r != null) {
                if (restName.isEmpty) restName = r.name;
                if (restAddress.isEmpty) restAddress = r.address.isNotEmpty ? r.address : r.city;
                if (restImage.isEmpty) restImage = r.image.isNotEmpty ? r.image : r.coverImage;
              }
            } catch (_) {}
          }
        }

        final existingCode = activeBooking?.shortGroupCode ?? '';
        final code = (groupData['inviteCode'] ?? existingCode).toString();
        final effectiveCode = code.isNotEmpty ? code : 'GRP4';
        final link = (groupData['inviteUrl'] ?? activeBooking?.inviteLink ?? '').toString();

        activeBooking = GroupBooking(
          id: groupId,
          restaurantName: restName.isNotEmpty ? restName : 'Restaurant',
          restaurantAddress: restAddress,
          restaurantImage: restImage,
          hostName: host,
          hostPhone: reservation?['customerPhone']?.toString() ?? (activeBooking?.hostPhone ?? ''),
          hostEmail: reservation?['customerEmail']?.toString() ?? (activeBooking?.hostEmail ?? ''),
          date: dateStr,
          time: timeStr,
          guestCount: memberLimit,
          seatingPreference: reservation?['tableName']?.toString() ?? (activeBooking?.seatingPreference ?? 'Standard'),
          tablePreference: reservation?['tableName']?.toString() ?? (activeBooking?.tablePreference ?? 'Table 1'),
          specialRequests: reservation?['specialRequest']?.toString() ?? (activeBooking?.specialRequests ?? ''),
          preOrderFood: true,
          inviteLink: link.isNotEmpty ? link : (activeBooking?.inviteLink ?? ''),
          shortGroupCode: effectiveCode,
          paymentMode: backendPaymentMode,
          totalBookingAmount: totalBookingAmount,
        );

        final membersList = groupData['members'] is List ? groupData['members'] as List : [];
        _guestOrders.clear();
        if (membersList.isNotEmpty) {
          for (final m in membersList) {
            if (m is Map) {
              final mId = m['id']?.toString() ?? 'g${_guestOrders.length + 1}';
              final dName = m['displayName']?.toString() ?? 'Guest';
              final isHost = m['host'] == true || m['isHost'] == true;
              final formattedName = isHost && !dName.contains('(Host)') ? '$dName (Host)' : dName;
              _guestOrders.add(GroupGuestOrder(
                guestId: mId,
                guestName: formattedName,
                items: <GroupGuestItem>[],
                status: GroupGuestStatus.joined,
                paymentStatus: GroupPaymentStatus.pending,
              ));
            }
          }
        }

        // GUARANTEE: Host is ALWAYS added as a joined guest, NEVER pending!
        if (!_guestOrders.any((g) => g.guestName.contains('(Host)'))) {
          _guestOrders.insert(0, GroupGuestOrder(
            guestId: 'host_1',
            guestName: host.contains('(Host)') ? host : '$host (Host)',
            items: <GroupGuestItem>[],
            status: GroupGuestStatus.joined,
            paymentStatus: GroupPaymentStatus.pending,
          ));
        }

        saveToStorage();
      }

      // Fetch live group food orders from backend
      try {
        final ordersData = await repo.getGroupOrders(groupId);
        if (ordersData.isNotEmpty) {
          final ordersList = ordersData['orders'] is List ? ordersData['orders'] as List : [];
          final backendTotal = (ordersData['total'] as num?)?.toDouble();
          if (backendTotal != null && backendTotal > 0) {
            totalBookingAmount = backendTotal;
          }

          // Clear items on all members before attaching live backend orders
          for (final g in _guestOrders) {
            g.items.clear();
          }

          for (final o in ordersList) {
            if (o is Map) {
              final custName = o['customerName']?.toString() ?? '';
              final custId = o['customerId']?.toString() ?? '';
              final rawItems = o['items'] is List ? o['items'] as List : [];

              GroupGuestOrder? guestOrder;
              if (custId.isNotEmpty) {
                final idx = _guestOrders.indexWhere((g) => g.guestId == custId);
                if (idx >= 0) guestOrder = _guestOrders[idx];
              }
              if (guestOrder == null && custName.isNotEmpty) {
                final normCust = custName.toLowerCase().trim();
                final idx = _guestOrders.indexWhere((g) {
                  final normG = g.guestName.toLowerCase().replaceAll('(host)', '').trim();
                  return normG == normCust || normG.contains(normCust) || normCust.contains(normG);
                });
                if (idx >= 0) guestOrder = _guestOrders[idx];
              }
              if (guestOrder == null) {
                guestOrder = GroupGuestOrder(
                  guestId: custId.isNotEmpty ? custId : 'g${_guestOrders.length + 1}',
                  guestName: custName.isNotEmpty ? custName : 'Guest ${_guestOrders.length + 1}',
                  items: <GroupGuestItem>[],
                  status: GroupGuestStatus.orderSubmitted,
                );
                _guestOrders.add(guestOrder);
              }

              guestOrder.status = GroupGuestStatus.orderSubmitted;
              for (final item in rawItems) {
                if (item is Map) {
                  final itemName = item['itemName']?.toString() ?? 'Item';
                  final itemPrice = (item['unitPrice'] as num?)?.toDouble() ?? 0.0;
                  final qty = (item['quantity'] as num?)?.toInt() ?? 1;
                  final isVeg = item['isVeg'] == true;
                  final itemId = item['id']?.toString() ?? item['menuItemId']?.toString() ?? '';

                  final existingIdx = guestOrder.items.indexWhere((i) => i.name == itemName);
                  if (existingIdx >= 0) {
                    guestOrder.items[existingIdx].quantity += qty;
                  } else {
                    guestOrder.items.add(GroupGuestItem(
                      id: itemId,
                      name: itemName,
                      price: itemPrice,
                      isVeg: isVeg,
                      quantity: qty,
                    ));
                  }
                }
              }
            }
          }
        }
      } catch (orderErr) {
        debugPrint('Group orders fetch notice (may have no orders yet): $orderErr');
      }
    } catch (e) {
      debugPrint('Sync group booking from backend error: $e');
      if (!_guestOrders.any((g) => g.guestName.contains('(Host)'))) {
        final host = activeBooking?.hostName.isNotEmpty == true ? activeBooking!.hostName : 'Host';
        _guestOrders.insert(0, GroupGuestOrder(
          guestId: 'host_1',
          guestName: host.contains('(Host)') ? host : '$host (Host)',
          items: <GroupGuestItem>[],
          status: GroupGuestStatus.joined,
          paymentStatus: GroupPaymentStatus.pending,
        ));
      }
    } finally {
      _isLoadingBackend = false;
      notifyListeners();
    }
  }

  void setPaymentMode(String mode) {
    paymentMode = mode;
    if (mode == 'HOST_PAYS' && isFullPaidByHost) {
      for (final g in _guestOrders) {
        g.paymentStatus = GroupPaymentStatus.paid;
        g.isCoveredByHost = (g.guestId != 'g1');
      }
    }
    notifyListeners();
  }

  void setTotalBookingAmount(double amt) {
    totalBookingAmount = amt;
    notifyListeners();
  }

  void payFullAmountByHost() {
    isFullPaidByHost = true;
    paymentMode = 'HOST_PAYS';
    for (final g in _guestOrders) {
      g.paymentStatus = GroupPaymentStatus.paid;
      g.isCoveredByHost = (g.guestId != 'g1');
      g.paidAmount = (g.guestId == 'g1') ? groupGrandTotal : 0.0;
    }
    notifyListeners();
  }

  void payGuestShare(String guestId) {
    final index = _guestOrders.indexWhere((g) => g.guestId == guestId);
    if (index >= 0) {
      _guestOrders[index].paymentStatus = GroupPaymentStatus.paid;
      _guestOrders[index].paidAmount = individualShareAmount;
      _guestOrders[index].isCoveredByHost = false;
      notifyListeners();
    }
  }

  int notifyPendingGuestsForPayment() {
    int notified = 0;
    for (final g in _guestOrders) {
      if (g.paymentStatus == GroupPaymentStatus.pending && g.guestId != 'g1') {
        notified++;
      }
    }
    return notified;
  }

  void createGroupBooking({
    String restaurantName = '',
    String restaurantAddress = '',
    String restaurantImage = '',
    required String hostName,
    required String phone,
    required String email,
    required int guestCount,
    required String date,
    required String time,
    required String seatingPref,
    required String tablePref,
    required String specialReq,
    required bool preOrder,
    String? backendId,
    int version = 0,
    String? inviteLink,
    String? inviteCode,
    String initialPaymentMode = 'SPLIT_EQUAL',
    double initialAmount = 0.0,
  }) {
    final newId = (backendId != null && backendId.isNotEmpty) ? backendId : 'GRP-${(1000 + _guestOrders.length * 111).toString()}';
    paymentMode = initialPaymentMode;
    totalBookingAmount = initialAmount;
    isFullPaidByHost = false;

    activeBooking = GroupBooking(
      id: newId,
      restaurantName: restaurantName,
      restaurantAddress: restaurantAddress,
      restaurantImage: restaurantImage,
      hostName: hostName,
      hostPhone: phone,
      hostEmail: email,
      date: date,
      time: time,
      guestCount: guestCount,
      seatingPreference: seatingPref,
      tablePreference: tablePref,
      specialRequests: specialReq,
      preOrderFood: preOrder,
      inviteLink: inviteLink ?? '',
      shortGroupCode: inviteCode ?? '',
      version: version,
      paymentMode: initialPaymentMode,
      totalBookingAmount: initialAmount,
      isFullPaymentPaid: false,
    );

    _guestOrders.clear();
    _guestOrders.add(GroupGuestOrder(
      guestId: 'g1',
      guestName: '$hostName (Host)',
      items: <GroupGuestItem>[],
      status: GroupGuestStatus.joined,
      paymentStatus: GroupPaymentStatus.pending,
      paidAmount: 0.0,
      isCoveredByHost: false,
    ));

    saveToStorage();
    notifyListeners();
  }

  void joinGuest(String name, String phone) {
    final cleanName = name.trim().isNotEmpty ? name.trim() : 'Guest ${_guestOrders.length + 1}';
    final isCovered = (paymentMode == 'HOST_PAYS' && isFullPaidByHost);

    final draftRest = BookingDraftState.instance.restaurant;
    activeBooking ??= GroupBooking(
      id: 'GRP-${(1000 + DateTime.now().millisecond).toString()}',
      restaurantName: draftRest?.name.isNotEmpty == true ? draftRest!.name : 'Restaurant',
      restaurantAddress: draftRest?.address.isNotEmpty == true ? draftRest!.address : (draftRest?.city ?? ''),
      restaurantImage: draftRest?.image.isNotEmpty == true ? draftRest!.image : (draftRest?.coverImage ?? ''),
      hostName: 'Host',
      hostPhone: phone,
      hostEmail: '',
      date: 'Today',
      time: '7:30 PM',
      guestCount: 4,
      seatingPreference: 'Indoor AC',
      tablePreference: 'Table 1',
      specialRequests: '',
      preOrderFood: true,
      inviteLink: '',
      shortGroupCode: 'GRP4',
      paymentMode: paymentMode,
      totalBookingAmount: totalBookingAmount,
    );

    final existingIndex = _guestOrders.indexWhere((g) => g.guestName.toLowerCase() == cleanName.toLowerCase());
    if (existingIndex >= 0) {
      _guestOrders[existingIndex].status = GroupGuestStatus.ordering;
      if (isCovered) {
        _guestOrders[existingIndex].paymentStatus = GroupPaymentStatus.paid;
        _guestOrders[existingIndex].isCoveredByHost = true;
      }
    } else {
      _guestOrders.add(GroupGuestOrder(
        guestId: 'g${_guestOrders.length + 1}',
        guestName: cleanName,
        items: <GroupGuestItem>[],
        status: GroupGuestStatus.ordering,
        paymentStatus: isCovered ? GroupPaymentStatus.paid : GroupPaymentStatus.pending,
        paidAmount: 0.0,
        isCoveredByHost: isCovered,
      ));
    }
    notifyListeners();
  }

  void addGuestItem(String guestName, GroupGuestItem item) {
    var guestOrder = _guestOrders.firstWhere(
      (g) => g.guestName == guestName,
      orElse: () {
        final newGuest = GroupGuestOrder(
          guestId: 'g${_guestOrders.length + 1}',
          guestName: guestName,
          items: <GroupGuestItem>[],
          status: GroupGuestStatus.ordering,
        );
        _guestOrders.add(newGuest);
        return newGuest;
      },
    );

    final itemIndex = guestOrder.items.indexWhere((i) => i.name == item.name);
    if (itemIndex >= 0) {
      guestOrder.items[itemIndex].quantity++;
    } else {
      guestOrder.items.add(item);
    }
    notifyListeners();
  }

  void updateGuestItemQuantity(String guestName, String itemName, int delta) {
    final guestOrderIndex = _guestOrders.indexWhere((g) => g.guestName == guestName);
    if (guestOrderIndex >= 0) {
      final guestOrder = _guestOrders[guestOrderIndex];
      final itemIndex = guestOrder.items.indexWhere((i) => i.name == itemName);
      if (itemIndex >= 0) {
        guestOrder.items[itemIndex].quantity += delta;
        if (guestOrder.items[itemIndex].quantity <= 0) {
          guestOrder.items.removeAt(itemIndex);
        }
        notifyListeners();
      }
    }
  }

  void submitGuestOrder(String guestName) {
    final guestOrder = _guestOrders.firstWhere((g) => g.guestName == guestName);
    guestOrder.status = GroupGuestStatus.orderSubmitted;
    notifyListeners();
  }

  void updateGuestPaymentStatus(String guestName, GroupPaymentStatus status) {
    final guestOrder = _guestOrders.firstWhere((g) => g.guestName == guestName);
    guestOrder.paymentStatus = status;
    notifyListeners();
  }
}
