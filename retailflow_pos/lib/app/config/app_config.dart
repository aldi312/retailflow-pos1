class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.useMockData,
    required this.environmentName,
    this.connectTimeoutSeconds = 15,
    this.receiveTimeoutSeconds = 20,
  });

  final String apiBaseUrl;
  final bool useMockData;
  final String environmentName;
  final int connectTimeoutSeconds;
  final int receiveTimeoutSeconds;

  factory AppConfig.fromEnvironment() {
    const rawBaseUrl = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://127.0.0.1:8000',
    );
    const useMock = bool.fromEnvironment('USE_MOCK_DATA', defaultValue: true);
    const envName = String.fromEnvironment('APP_ENV', defaultValue: 'demo');

    return const AppConfig(
      apiBaseUrl: rawBaseUrl,
      useMockData: useMock,
      environmentName: envName,
    );
  }

  bool get isDemoMode => useMockData;
}
