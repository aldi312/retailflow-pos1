import '../domain/settings_repository.dart';
import '../domain/store_settings.dart';

class MockSettingsRepository implements SettingsRepository {
  StoreSettings _current = StoreSettings.defaults;

  @override
  Future<StoreSettings> fetchSettings() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return _current;
  }

  @override
  Future<StoreSettings> updateSettings(StoreSettings settings) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _current = settings;
    return _current;
  }
}
