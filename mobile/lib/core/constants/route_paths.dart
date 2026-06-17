abstract final class RoutePaths {
  static const login = '/login';
  static const register = '/register';
  static const dashboard = '/dashboard';
  static const products = '/products';
  static const addProduct = '/products/add';
  static const inventory = '/inventory';
  static const sales = '/sales';
  static const newSale = '/sales/new';
  static const saleDetail = '/sales/:id';
  static const reports = '/reports';
  static const settings = '/settings';
  static const workers = '/workers';
  static const addWorker = '/workers/add';
  static const workerDetail = '/workers/:id';
  static const customers = '/customers';
  static const customerDetail = '/customers/:id';

  // Worker-role specific dashboard (staff/worker role)
  static const workerDashboard = '/worker-dashboard';

  // For backward compatibility or internal routing
  static const home = dashboard;

  static String saleDetailPath(String id) => '/sales/$id';
  static String workerDetailPath(String id) => '/workers/$id';
  static String customerDetailPath(String id) => '/customers/$id';
}
