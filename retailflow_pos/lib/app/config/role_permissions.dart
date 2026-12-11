import 'package:flutter/material.dart';

import '../../shared/models/user_role.dart';
import '../router/route_paths.dart';

enum AppNavModule {
  dashboard,
  pos,
  products,
  categories,
  inventory,
  transactions,
  reports,
  users,
  settings,
}

class NavDestinationConfig {
  const NavDestinationConfig({
    required this.module,
    required this.label,
    required this.route,
    required this.icon,
    required this.selectedIcon,
    required this.allowedRoles,
  });

  final AppNavModule module;
  final String label;
  final String route;
  final IconData icon;
  final IconData selectedIcon;
  final Set<UserRole> allowedRoles;
}

/// UI presentation permissions only. Backend APIs remain the true authority.
class RolePermissions {
  RolePermissions._();

  static const List<NavDestinationConfig> allDestinations = [
    NavDestinationConfig(
      module: AppNavModule.dashboard,
      label: 'Dashboard',
      route: RoutePaths.dashboard,
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      allowedRoles: {
        UserRole.ownerAdmin,
        UserRole.cashier,
        UserRole.inventoryStaff,
      },
    ),
    NavDestinationConfig(
      module: AppNavModule.pos,
      label: 'Point of Sale',
      route: RoutePaths.pos,
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale_rounded,
      allowedRoles: {UserRole.ownerAdmin, UserRole.cashier},
    ),
    NavDestinationConfig(
      module: AppNavModule.products,
      label: 'Products',
      route: RoutePaths.products,
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2_rounded,
      allowedRoles: {UserRole.ownerAdmin, UserRole.inventoryStaff},
    ),
    NavDestinationConfig(
      module: AppNavModule.categories,
      label: 'Categories',
      route: RoutePaths.categories,
      icon: Icons.category_outlined,
      selectedIcon: Icons.category_rounded,
      allowedRoles: {UserRole.ownerAdmin, UserRole.inventoryStaff},
    ),
    NavDestinationConfig(
      module: AppNavModule.inventory,
      label: 'Inventory',
      route: RoutePaths.inventory,
      icon: Icons.warehouse_outlined,
      selectedIcon: Icons.warehouse_rounded,
      allowedRoles: {UserRole.ownerAdmin, UserRole.inventoryStaff},
    ),
    NavDestinationConfig(
      module: AppNavModule.transactions,
      label: 'Transactions',
      route: RoutePaths.transactions,
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
      allowedRoles: {UserRole.ownerAdmin, UserRole.cashier},
    ),
    NavDestinationConfig(
      module: AppNavModule.reports,
      label: 'Reports',
      route: RoutePaths.reports,
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart_rounded,
      allowedRoles: {UserRole.ownerAdmin},
    ),
    NavDestinationConfig(
      module: AppNavModule.users,
      label: 'Users',
      route: RoutePaths.users,
      icon: Icons.people_outline_rounded,
      selectedIcon: Icons.people_rounded,
      allowedRoles: {UserRole.ownerAdmin},
    ),
    NavDestinationConfig(
      module: AppNavModule.settings,
      label: 'Settings',
      route: RoutePaths.settings,
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      allowedRoles: {UserRole.ownerAdmin},
    ),
  ];

  static List<NavDestinationConfig> destinationsForRole(UserRole role) {
    return allDestinations
        .where((item) => item.allowedRoles.contains(role))
        .toList();
  }

  static bool canAccessRoute(UserRole role, String location) {
    if (location == RoutePaths.login || location == RoutePaths.forgotPassword) {
      return true;
    }
    if (location.startsWith(RoutePaths.pos) ||
        location.startsWith(RoutePaths.posSuccess)) {
      return role == UserRole.ownerAdmin || role == UserRole.cashier;
    }
    if (location.startsWith(RoutePaths.transactions)) {
      return role == UserRole.ownerAdmin || role == UserRole.cashier;
    }
    if (location.startsWith(RoutePaths.products) ||
        location.startsWith(RoutePaths.categories) ||
        location.startsWith(RoutePaths.inventory)) {
      return role == UserRole.ownerAdmin || role == UserRole.inventoryStaff;
    }
    if (location.startsWith(RoutePaths.reports) ||
        location.startsWith(RoutePaths.users) ||
        location.startsWith(RoutePaths.settings)) {
      return role == UserRole.ownerAdmin;
    }
    return true;
  }

  static String defaultHomeForRole(UserRole role) {
    switch (role) {
      case UserRole.ownerAdmin:
        return RoutePaths.dashboard;
      case UserRole.cashier:
        return RoutePaths.pos;
      case UserRole.inventoryStaff:
        return RoutePaths.inventory;
    }
  }
}
