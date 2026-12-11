import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/drf_auth_repository.dart';
import '../../features/auth/data/mock_auth_repository.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/categories/data/drf_category_repository.dart';
import '../../features/categories/data/mock_category_repository.dart';
import '../../features/categories/domain/category_repository.dart';
import '../../features/dashboard/data/drf_dashboard_repository.dart';
import '../../features/dashboard/data/mock_dashboard_repository.dart';
import '../../features/dashboard/domain/dashboard_repository.dart';
import '../../features/inventory/data/drf_inventory_repository.dart';
import '../../features/inventory/data/mock_inventory_repository.dart';
import '../../features/inventory/domain/inventory_repository.dart';
import '../../features/pos/data/drf_pos_repository.dart';
import '../../features/pos/data/mock_pos_repository.dart';
import '../../features/pos/domain/pos_repository.dart';
import '../../features/products/data/drf_product_repository.dart';
import '../../features/products/data/mock_product_repository.dart';
import '../../features/products/domain/product_repository.dart';
import '../../features/reports/data/drf_reports_repository.dart';
import '../../features/reports/data/mock_reports_repository.dart';
import '../../features/reports/domain/reports_repository.dart';
import '../../features/settings/data/drf_settings_repository.dart';
import '../../features/settings/data/mock_settings_repository.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../../features/transactions/data/drf_transaction_repository.dart';
import '../../features/transactions/data/mock_transaction_repository.dart';
import '../../features/transactions/domain/transaction_repository.dart';
import '../../features/users/data/drf_user_repository.dart';
import '../../features/users/data/mock_user_repository.dart';
import '../../features/users/domain/user_repository.dart';
import 'core_providers.dart';

// Singletons for shared demo state across Dashboard, Products, Inventory, POS, and Transactions.
final _mockProductRepoProvider = Provider<MockProductRepository>(
  (ref) => MockProductRepository(),
);
final _mockTransactionRepoProvider = Provider<MockTransactionRepository>(
  (ref) => MockTransactionRepository(),
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);
  if (config.useMockData) {
    return MockAuthRepository(tokenStorage: tokenStorage);
  }
  return DrfAuthRepository(
    apiClient: ref.watch(apiClientProvider),
    tokenStorage: tokenStorage,
  );
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockData) {
    return MockDashboardRepository(
      productRepository: ref.watch(_mockProductRepoProvider),
      transactionRepository: ref.watch(_mockTransactionRepoProvider),
    );
  }
  return DrfDashboardRepository(apiClient: ref.watch(apiClientProvider));
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockData) {
    return ref.watch(_mockProductRepoProvider);
  }
  return DrfProductRepository(apiClient: ref.watch(apiClientProvider));
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockData) {
    return MockCategoryRepository();
  }
  return DrfCategoryRepository(apiClient: ref.watch(apiClientProvider));
});

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockData) {
    return MockInventoryRepository(
      productRepository: ref.watch(_mockProductRepoProvider),
    );
  }
  return DrfInventoryRepository(apiClient: ref.watch(apiClientProvider));
});

final posRepositoryProvider = Provider<PosRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockData) {
    return MockPosRepository(
      productRepository: ref.watch(_mockProductRepoProvider),
      transactionRepository: ref.watch(_mockTransactionRepoProvider),
    );
  }
  return DrfPosRepository(apiClient: ref.watch(apiClientProvider));
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockData) {
    return ref.watch(_mockTransactionRepoProvider);
  }
  return DrfTransactionRepository(apiClient: ref.watch(apiClientProvider));
});

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockData) {
    return MockReportsRepository();
  }
  return DrfReportsRepository(apiClient: ref.watch(apiClientProvider));
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockData) {
    return MockUserRepository();
  }
  return DrfUserRepository(apiClient: ref.watch(apiClientProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockData) {
    return MockSettingsRepository();
  }
  return DrfSettingsRepository(apiClient: ref.watch(apiClientProvider));
});
