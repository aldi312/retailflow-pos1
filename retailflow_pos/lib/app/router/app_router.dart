import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_shell.dart';
import '../../core/widgets/state_views.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/categories/presentation/categories_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/inventory/presentation/inventory_screen.dart';
import '../../features/pos/presentation/pos_screen.dart';
import '../../features/pos/presentation/transaction_success_screen.dart';
import '../../features/products/presentation/product_detail_screen.dart';
import '../../features/products/presentation/product_form_screen.dart';
import '../../features/products/presentation/product_list_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transactions/domain/transaction.dart';
import '../../features/transactions/presentation/transaction_detail_screen.dart';
import '../../features/transactions/presentation/transactions_screen.dart';
import '../../features/users/presentation/users_screen.dart';
import '../config/role_permissions.dart';
import 'route_paths.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authControllerProvider, (_, __) {
      notifyListeners();
    });
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: RoutePaths.dashboard,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState.isInitializing) {
        return null;
      }

      final isPublicRoute =
          location == RoutePaths.login || location == RoutePaths.forgotPassword;

      if (!authState.isAuthenticated) {
        return isPublicRoute ? null : RoutePaths.login;
      }

      final user = authState.user!;
      if (isPublicRoute) {
        return RolePermissions.defaultHomeForRole(user.role);
      }

      if (!RolePermissions.canAccessRoute(user.role, location)) {
        return RolePermissions.defaultHomeForRole(user.role);
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RoutePaths.login,
        builder: (context, state) {
          final authState = ref.watch(authControllerProvider);
          if (authState.isInitializing) {
            return const Scaffold(
              body: LoadingView(message: 'Restoring session...'),
            );
          }
          return const LoginScreen();
        },
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          final authState = ref.watch(authControllerProvider);
          if (authState.isInitializing) {
            return const Scaffold(
              body: LoadingView(message: 'Loading RetailFlow POS...'),
            );
          }
          return AppShell(currentLocation: state.matchedLocation, child: child);
        },
        routes: [
          GoRoute(
            path: RoutePaths.dashboard,
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: RoutePaths.pos,
            builder: (context, state) => const PosScreen(),
          ),
          GoRoute(
            path: RoutePaths.posSuccess,
            builder: (context, state) => TransactionSuccessScreen(
              transaction: state.extra as TransactionRecord?,
            ),
          ),
          GoRoute(
            path: RoutePaths.products,
            builder: (context, state) => const ProductListScreen(),
          ),
          GoRoute(
            path: RoutePaths.productCreate,
            builder: (context, state) => const ProductFormScreen(),
          ),
          GoRoute(
            path: '/products/:id',
            builder: (context, state) =>
                ProductDetailScreen(productId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/products/:id/edit',
            builder: (context, state) =>
                ProductFormScreen(productId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: RoutePaths.categories,
            builder: (context, state) => const CategoriesScreen(),
          ),
          GoRoute(
            path: RoutePaths.inventory,
            builder: (context, state) => const InventoryScreen(),
          ),
          GoRoute(
            path: RoutePaths.transactions,
            builder: (context, state) => const TransactionsScreen(),
          ),
          GoRoute(
            path: '/transactions/:id',
            builder: (context, state) => TransactionDetailScreen(
              transactionId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: RoutePaths.reports,
            builder: (context, state) => const ReportsScreen(),
          ),
          GoRoute(
            path: RoutePaths.users,
            builder: (context, state) => const UsersScreen(),
          ),
          GoRoute(
            path: RoutePaths.settings,
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
});
