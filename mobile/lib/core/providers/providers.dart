import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/route_paths.dart';
import '../routing/router_notifier.dart';
import '../../features/dashboard/presentation/screens/main_navigation_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/worker_dashboard_screen.dart';
import '../../features/authentication/presentation/screens/login_screen.dart';
import '../../features/authentication/presentation/screens/register_screen.dart';
import '../../features/authentication/presentation/session_notifier.dart';
import '../../features/products/presentation/screens/product_list_screen.dart';
import '../../features/products/presentation/screens/add_product_screen.dart';
import '../../features/sales/presentation/screens/sales_screen.dart';
import '../../features/sales/presentation/screens/new_sale_screen.dart';
import '../../features/sales/presentation/screens/sale_detail_screen.dart';
import '../../features/workers/presentation/screens/workers_screen.dart';
import '../../features/workers/presentation/screens/add_worker_screen.dart';
import '../../features/workers/presentation/screens/worker_detail_screen.dart';
import '../../features/customers/presentation/screens/customers_screen.dart';
import '../../features/customers/presentation/screens/customer_detail_screen.dart';

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  final notifier = RouterNotifier();
  ref.listen(sessionNotifierProvider, (previous, next) => notifier.ping());
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// Controls which tab index is active in [MainNavigationScreen].
/// Anything can write to this to switch tabs programmatically.
final tabIndexProvider = StateProvider<int>((ref) => 0);

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(routerNotifierProvider);

  return GoRouter(
    initialLocation: RoutePaths.dashboard,
    refreshListenable: refresh,
    routes: [
      GoRoute(path: RoutePaths.login, builder: (context, state) => const LoginScreen()),
      GoRoute(path: RoutePaths.register, builder: (context, state) => const RegisterScreen()),

      // ─── Admin/Owner navigation shell ─────────────────────
      GoRoute(path: RoutePaths.dashboard, builder: (context, state) => const MainNavigationScreen()),

      // ─── Worker navigation shell ───────────────────────────
      GoRoute(path: RoutePaths.workerDashboard, builder: (context, state) => const WorkerNavigationScreen()),

      // ─── Products ──────────────────────────────────────────
      GoRoute(path: RoutePaths.products, builder: (context, state) => const ProductListScreen()),
      GoRoute(path: RoutePaths.addProduct, builder: (context, state) => const AddProductScreen()),

      // ─── Sales ─────────────────────────────────────────────
      GoRoute(path: RoutePaths.sales, builder: (context, state) => const SalesScreen()),
      GoRoute(path: RoutePaths.newSale, builder: (context, state) => const NewSaleScreen()),
      GoRoute(
        path: RoutePaths.saleDetail,
        builder: (context, state) => SaleDetailScreen(saleId: state.pathParameters['id']!),
      ),

      // ─── Workers ───────────────────────────────────────────
      GoRoute(path: RoutePaths.workers, builder: (context, state) => const WorkersScreen()),
      GoRoute(path: RoutePaths.addWorker, builder: (context, state) => const AddWorkerScreen()),
      GoRoute(
        path: RoutePaths.workerDetail,
        builder: (context, state) => WorkerDetailScreen(workerId: state.pathParameters['id']!),
      ),

      // ─── Customers ─────────────────────────────────────────
      GoRoute(path: RoutePaths.customers, builder: (context, state) => const CustomersScreen()),
      GoRoute(
        path: RoutePaths.customerDetail,
        builder: (context, state) => CustomerDetailScreen(customerId: state.pathParameters['id']!),
      ),
    ],
    redirect: (context, state) {
      final user = ref.read(sessionNotifierProvider);
      final loc = state.matchedLocation;

      final isOnAuth = loc == RoutePaths.login || loc == RoutePaths.register;

      // Not logged in → go to login
      if (user == null && !isOnAuth) return RoutePaths.login;

      // Logged in but on auth pages → route to correct dashboard
      if (user != null && isOnAuth) {
        return _dashboardFor(user.role);
      }

      // Logged in as staff but trying to access admin pages → redirect to worker dashboard
      if (user != null && user.role == 'staff') {
        final adminOnlyPaths = [RoutePaths.dashboard, RoutePaths.workers, RoutePaths.addWorker];
        if (adminOnlyPaths.contains(loc) || loc.startsWith('/workers/')) {
          return RoutePaths.workerDashboard;
        }
      }

      return null;
    },
  );
});

/// Returns the correct home route for a given role string.
String _dashboardFor(String role) {
  switch (role) {
    case 'staff':
      return RoutePaths.workerDashboard;
    case 'owner':
    case 'manager':
    default:
      return RoutePaths.dashboard;
  }
}
