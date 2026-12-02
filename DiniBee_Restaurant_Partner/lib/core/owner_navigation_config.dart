import 'package:flutter/material.dart';

import 'app_routes.dart';
import 'business_service.dart';

enum OwnerModule { home, menu, foodOrders, diniTicket, takeaway, reservations }

class OwnerNavigationItem {
  const OwnerNavigationItem({
    required this.module,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.route,
  });

  final OwnerModule module;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String route;
}

const _home = OwnerNavigationItem(
  module: OwnerModule.home,
  icon: Icons.home_outlined,
  selectedIcon: Icons.home_rounded,
  label: 'Home',
  route: AppRoutes.dashboard,
);
const _menu = OwnerNavigationItem(
  module: OwnerModule.menu,
  icon: Icons.restaurant_menu_outlined,
  selectedIcon: Icons.restaurant_menu_rounded,
  label: 'Menu',
  route: AppRoutes.menu,
);
const _foodOrders = OwnerNavigationItem(
  module: OwnerModule.foodOrders,
  icon: Icons.room_service_outlined,
  selectedIcon: Icons.room_service_rounded,
  label: 'Food Orders',
  route: AppRoutes.foodOrders,
);
const _diniTicket = OwnerNavigationItem(
  module: OwnerModule.diniTicket,
  icon: Icons.confirmation_number_outlined,
  selectedIcon: Icons.confirmation_number_rounded,
  label: 'DiniTicket',
  route: AppRoutes.diniTicket,
);
const _takeaway = OwnerNavigationItem(
  module: OwnerModule.takeaway,
  icon: Icons.shopping_bag_outlined,
  selectedIcon: Icons.shopping_bag_rounded,
  label: 'Takeaway',
  route: AppRoutes.takeaway,
);
const _reservations = OwnerNavigationItem(
  module: OwnerModule.reservations,
  icon: Icons.calendar_month_outlined,
  selectedIcon: Icons.calendar_month_rounded,
  label: 'Reservations',
  route: AppRoutes.reservations,
);

List<OwnerNavigationItem> ownerNavigationItems([
  Set<BusinessService>? services,
]) {
  return const <OwnerNavigationItem>[
    _home,
    _menu,
    _foodOrders,
    _diniTicket,
    _takeaway,
    _reservations,
  ];
}

BusinessService? requiredServiceFor(OwnerModule module) => null;

OwnerModule ownerModuleFromLegacyIndex(int index) => switch (index) {
      1 => OwnerModule.menu,
      2 => OwnerModule.foodOrders,
      3 => OwnerModule.diniTicket,
      4 => OwnerModule.takeaway,
      5 => OwnerModule.reservations,
      _ => OwnerModule.home,
    };
