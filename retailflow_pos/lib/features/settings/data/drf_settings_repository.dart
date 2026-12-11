import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../domain/settings_repository.dart';
import '../domain/store_settings.dart';

class DrfSettingsRepository implements SettingsRepository {
  DrfSettingsRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<StoreSettings> fetchSettings() {
    return _apiClient.get<StoreSettings>(
      ApiEndpoints.settings,
      parser: (data) => StoreSettings.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<StoreSettings> updateSettings(StoreSettings settings) {
    return _apiClient.patch<StoreSettings>(
      ApiEndpoints.settings,
      data: settings.toApiPayload(),
      parser: (data) => StoreSettings.fromJson(data as Map<String, dynamic>),
    );
  }
}
