import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/config/role_permissions.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/pos/application/pos_controller.dart';
import '../../shared/providers/core_providers.dart';
import 'confirm_dialog.dart';
import 'demo_mode_banner.dart';
import 'responsive_layout.dart';
import 'status_badge.dart';

class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  final String currentLocation;
  final Widget child;

  String _titleForLocation(List<NavDestinationConfig> destinations) {
    for (final dest in destinations) {
      if (currentLocation.startsWith(dest.route)) {
        return dest.label;
      }
    }
    return 'RetailFlow POS';
  }

  int _selectedIndex(List<NavDestinationConfig> destinations) {
    final idx = destinations.indexWhere(
      (d) => currentLocation.startsWith(d.route),
    );
    return idx < 0 ? 0 : idx;
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign Out',
      message: 'Are you sure you want to sign out of RetailFlow POS?',
      confirmLabel: 'Sign Out',
    );
    if (confirmed) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  Future<void> _selectStore(
    BuildContext context,
    WidgetRef ref,
    String storeId,
  ) async {
    final cart = ref.read(posControllerProvider);
    if (cart.items.isNotEmpty ||
        cart.isSubmitting ||
        cart.checkoutOutcomeUncertain) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Finish or clear the current cart before changing stores.'),
        ),
      );
      return;
    }
    final user = ref.read(authControllerProvider).user;
    if (user != null) {
      for (final membership in user.memberships) {
        if (membership.storeId == storeId) {
          await ref
              .read(authControllerProvider.notifier)
              .selectStore(membership);
          return;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final store = ref.watch(storeContextProvider);
    final screenSize = ResponsiveBreakpoints.of(context);

    if (user == null) {
      return Scaffold(body: child);
    }

    final destinations = RolePermissions.destinationsForRole(user.role);
    final selectedIdx = _selectedIndex(destinations);
    final pageTitle = _titleForLocation(destinations);

    final topBar = AppBar(
      title: Text(pageTitle),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1),
      ),
      actions: [
        if (user.memberships.length > 1)
          PopupMenuButton<String>(
            tooltip: 'Select store',
            initialValue: user.storeId,
            onSelected: (storeId) => _selectStore(context, ref, storeId),
            itemBuilder: (context) => user.memberships
                .map(
                  (membership) => PopupMenuItem<String>(
                    value: membership.storeId,
                    child: Row(
                      children: [
                        if (membership.storeId == user.storeId)
                          const Icon(Icons.check, size: 16)
                        else
                          const SizedBox(width: 16),
                        const SizedBox(width: 8),
                        Expanded(child: Text(membership.storeName)),
                      ],
                    ),
                  ),
                )
                .toList(),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Icon(Icons.store_outlined),
            ),
          ),
        if (screenSize != ScreenSize.mobile) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: StatusBadge(label: store.storeName, tone: BadgeTone.neutral),
          ),
          const SizedBox(width: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: StatusBadge(
              label: user.role.displayName,
              tone: BadgeTone.info,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        PopupMenuButton<String>(
          tooltip: 'Account menu',
          onSelected: (value) {
            if (value == 'logout') _confirmLogout(context, ref);
          },
          itemBuilder: (_) => [
            PopupMenuItem<String>(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.fullName,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    user.email,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem<String>(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout_rounded, size: 18),
                  SizedBox(width: 8),
                  Text('Sign Out'),
                ],
              ),
            ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  child: Text(
                    user.fullName.isNotEmpty
                        ? user.fullName[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                if (screenSize == ScreenSize.desktop) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    user.fullName,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const Icon(Icons.arrow_drop_down_rounded, size: 20),
                ],
              ],
            ),
          ),
        ),
      ],
    );

    if (screenSize == ScreenSize.mobile) {
      final bottomItems = destinations.take(4).toList();
      final bottomIdx = bottomItems.indexWhere(
        (d) => currentLocation.startsWith(d.route),
      );

      return Scaffold(
        appBar: topBar,
        drawer: Drawer(
          child: SafeArea(
            child: _SidebarContent(
              destinations: destinations,
              selectedIndex: selectedIdx,
              storeName: store.storeName,
              onSelect: (route) {
                Navigator.of(context).pop();
                context.go(route);
              },
              onLogout: () {
                Navigator.of(context).pop();
                _confirmLogout(context, ref);
              },
            ),
          ),
        ),
        body: Column(
          children: [
            const DemoModeBanner(),
            Expanded(child: child),
          ],
        ),
        bottomNavigationBar: bottomItems.length >= 2
            ? NavigationBar(
                selectedIndex: bottomIdx < 0 ? 0 : bottomIdx,
                onDestinationSelected: (idx) =>
                    context.go(bottomItems[idx].route),
                destinations: bottomItems
                    .map(
                      (d) => NavigationDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: d.label,
                      ),
                    )
                    .toList(),
              )
            : null,
      );
    }

    if (screenSize == ScreenSize.tablet) {
      return Scaffold(
        body: Column(
          children: [
            const DemoModeBanner(),
            Expanded(
              child: Row(
                children: [
                  NavigationRail(
                    selectedIndex: selectedIdx,
                    labelType: NavigationRailLabelType.all,
                    backgroundColor: AppColors.surface,
                    onDestinationSelected: (idx) =>
                        context.go(destinations[idx].route),
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusSm,
                          ),
                        ),
                        child: const Icon(
                          Icons.point_of_sale_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    destinations: destinations
                        .map(
                          (d) => NavigationRailDestination(
                            icon: Icon(d.icon),
                            selectedIcon: Icon(d.selectedIcon),
                            label: Text(d.label),
                          ),
                        )
                        .toList(),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: Scaffold(appBar: topBar, body: child),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Desktop layout
    return Scaffold(
      body: Column(
        children: [
          const DemoModeBanner(),
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: 248,
                  child: Material(
                    color: AppColors.surface,
                    child: _SidebarContent(
                      destinations: destinations,
                      selectedIndex: selectedIdx,
                      storeName: store.storeName,
                      onSelect: (route) => context.go(route),
                      onLogout: () => _confirmLogout(context, ref),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: Scaffold(appBar: topBar, body: child),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  const _SidebarContent({
    required this.destinations,
    required this.selectedIndex,
    required this.storeName,
    required this.onSelect,
    required this.onLogout,
  });

  final List<NavDestinationConfig> destinations;
  final int selectedIndex;
  final String storeName;
  final ValueChanged<String> onSelect;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: const Icon(
                  Icons.point_of_sale_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('RetailFlow POS', style: textTheme.titleMedium),
                    Text(
                      storeName,
                      style: textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.sm),
            itemCount: destinations.length,
            itemBuilder: (context, index) {
              final item = destinations[index];
              final isSelected = index == selectedIndex;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: ListTile(
                  dense: true,
                  selected: isSelected,
                  selectedTileColor: const Color(0x140F2942),
                  selectedColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  leading: Icon(isSelected ? item.selectedIcon : item.icon),
                  title: Text(
                    item.label,
                    style: textTheme.labelLarge?.copyWith(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                  onTap: () => onSelect(item.route),
                ),
              );
            },
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: ListTile(
            dense: true,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            leading: const Icon(Icons.logout_rounded, color: AppColors.error),
            title: Text(
              'Sign Out',
              style: textTheme.labelLarge?.copyWith(color: AppColors.error),
            ),
            onTap: onLogout,
          ),
        ),
      ],
    );
  }
}
