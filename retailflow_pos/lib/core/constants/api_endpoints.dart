class ApiEndpoints {
  ApiEndpoints._();

  // Auth
  static const String authLogin = '/api/v1/auth/login/';
  static const String authRefresh = '/api/v1/auth/refresh/';
  static const String authLogout = '/api/v1/auth/logout/';
  static const String authForgotPassword = '/api/v1/auth/password-reset/';
  static const String authMe = '/api/v1/auth/me/';

  // Dashboard
  static const String dashboard = '/api/v1/dashboard/';

  // Products
  static const String products = '/api/v1/products/';
  static String productById(String id) => '/api/v1/products/$id/';
  static String productImage(String id) => '/api/v1/products/$id/image/';

  // Categories
  static const String categories = '/api/v1/categories/';
  static String categoryById(String id) => '/api/v1/categories/$id/';

  // Inventory
  static const String inventory = '/api/v1/inventory/';
  static const String inventoryAdjustments = '/api/v1/inventory/adjustments/';
  static const String inventoryMovements = '/api/v1/inventory/movements/';

  // Transactions / POS
  static const String transactions = '/api/v1/transactions/';
  static String transactionById(String id) => '/api/v1/transactions/$id/';

  // Reports
  static const String salesReports = '/api/v1/reports/sales/';

  // Users
  static const String users = '/api/v1/users/';
  static String userById(String id) => '/api/v1/users/$id/';

  // Settings
  static const String settings = '/api/v1/settings/';
}
