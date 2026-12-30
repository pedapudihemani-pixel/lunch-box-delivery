class ApiConfig {
  ApiConfig._();
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://akuveeratech.com:3012/api/v1',
  );
  static const Duration timeout = Duration(seconds: 20);
}
