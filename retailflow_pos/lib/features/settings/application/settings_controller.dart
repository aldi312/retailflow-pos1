import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/store_settings.dart';

class SettingsController extends AsyncNotifier<StoreSettings> {
  @override
  Future<StoreSettings> build() async {
    ref.watch(activeStoreIdProvider);
    return ref.read(settingsRepositoryProvider).fetchSettings();
  }

  Future<StoreSettings> save(StoreSettings settings) async {
    final updated =
        await ref.read(settingsRepositoryProvider).updateSettings(settings);
    state = AsyncValue.data(updated);
    return updated;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(settingsRepositoryProvider).fetchSettings(),
    );
  }
}

final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, StoreSettings>(
  SettingsController.new,
);
