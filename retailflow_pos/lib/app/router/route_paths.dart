class RoutePaths {
  RoutePaths._();

  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';
  static const String dashboard = '/dashboard';
  static const String pos = '/pos';
  static const String posSuccess = '/pos/success';
  static const String products = '/products';
  static const String productCreate = '/products/new';
  static String productDetail(String id) => '/products/$id';
  static String productEdit(String id) => '/products/$id/edit';
  static const String categories = '/categories';
  static const String inventory = '/inventory';
  static const String transactions = '/transactions';
  static String transactionDetail(String id) => '/transactions/$id';
  static const String reports = '/reports';
  static const String users = '/users';
  static const String settings = '/settings';
}
