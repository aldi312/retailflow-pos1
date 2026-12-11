import 'store_settings.dart';

abstract class SettingsRepository {
  Future<StoreSettings> fetchSettings();
  Future<StoreSettings> updateSettings(StoreSettings settings);
}
