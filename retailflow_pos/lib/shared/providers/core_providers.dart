import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/network/token_storage.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/settings/application/settings_controller.dart';
import '../models/store_context.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SharedPreferencesTokenStorage(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);

  return ApiClient(
    config: config,
    tokenStorage: tokenStorage,
    onSessionExpired: () {
      ref.read(authControllerProvider.notifier).handleSessionExpired();
    },
  );
});

final activeStoreIdProvider = Provider<String?>((ref) {
  return ref
      .watch(authControllerProvider.select((state) => state.user?.storeId));
});

/// Active store context. API mode uses the selected backend membership and
/// the Indonesia currency convention used by the Django deployment.
final storeContextProvider = Provider<StoreContext>((ref) {
  final config = ref.watch(appConfigProvider);
  if (!config.useMockData) {
    final user =
        ref.watch(authControllerProvider.select((state) => state.user));
    if (user == null) return StoreContext.empty;
    return StoreContext(
      storeId: user.storeId,
      storeName: user.storeName,
      currencyCode: 'IDR',
      currencySymbol: 'Rp',
      decimalDigits: 0,
      taxRatePercent: 0,
      localeCode: 'id_ID',
    );
  }
  final settingsAsync = ref.watch(settingsControllerProvider);
  return settingsAsync.valueOrNull?.toStoreContext() ??
      StoreContext.defaultStore;
});
