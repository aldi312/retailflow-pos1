import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/core_providers.dart';
import '../../../shared/models/user_role.dart';
import '../../auth/application/auth_controller.dart';
import '../domain/dashboard_summary.dart';

class DashboardController extends AsyncNotifier<DashboardSummary> {
  @override
  Future<DashboardSummary> build() {
    ref.watch(activeStoreIdProvider);
    final role = ref.watch(
      authControllerProvider.select((state) => state.user?.role),
    );
    return ref.read(dashboardRepositoryProvider).fetchDashboardSummary(
          includeSales: role != UserRole.inventoryStaff,
        );
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(dashboardRepositoryProvider).fetchDashboardSummary(
            includeSales: ref.read(authControllerProvider).user?.role !=
                UserRole.inventoryStaff,
          ),
    );
  }
}

final dashboardControllerProvider =
    AsyncNotifierProvider<DashboardController, DashboardSummary>(
  DashboardController.new,
);
