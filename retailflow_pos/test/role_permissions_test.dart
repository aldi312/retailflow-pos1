import 'package:flutter_test/flutter_test.dart';
import 'package:retailflow_pos/app/config/role_permissions.dart';
import 'package:retailflow_pos/app/router/route_paths.dart';
import 'package:retailflow_pos/shared/models/user_role.dart';

void main() {
  test('Cashier role sees Dashboard, POS, and Transactions only', () {
    final destinations = RolePermissions.destinationsForRole(UserRole.cashier);
    final modules = destinations.map((d) => d.module).toSet();

    expect(modules, contains(AppNavModule.dashboard));
    expect(modules, contains(AppNavModule.pos));
    expect(modules, contains(AppNavModule.transactions));
    expect(modules, isNot(contains(AppNavModule.users)));
    expect(modules, isNot(contains(AppNavModule.settings)));
  });

  test('Inventory Staff cannot access POS or Settings routes', () {
    expect(
      RolePermissions.canAccessRoute(
        UserRole.inventoryStaff,
        RoutePaths.inventory,
      ),
      isTrue,
    );
    expect(
      RolePermissions.canAccessRoute(UserRole.inventoryStaff, RoutePaths.pos),
      isFalse,
    );
    expect(
      RolePermissions.canAccessRoute(
        UserRole.inventoryStaff,
        RoutePaths.settings,
      ),
      isFalse,
    );
  });

  test('Owner/Admin has access to all modules', () {
    final destinations = RolePermissions.destinationsForRole(
      UserRole.ownerAdmin,
    );
    expect(destinations.length, AppNavModule.values.length);
  });
}
