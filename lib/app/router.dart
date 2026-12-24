import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/models.dart';
import '../state/auth_controller.dart';
import '../ui/screens/auth_screens.dart';
import '../ui/screens/user_screens.dart';
import '../ui/screens/admin_screens.dart';
import '../ui/screens/cargo_detail_screen.dart';

GoRouter buildRouter(AuthController auth) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: auth,
    redirect: (context, state) {
      if (auth.loading) return null;
      final loggedIn = auth.user != null;
      final location = state.uri.path;
      final authRoute = location == '/login' || location == '/register';

      if (!loggedIn) return authRoute ? null : '/login';
      if (authRoute) {
        return auth.user!.role == UserRole.admin ? '/admin' : '/';
      }
      if (auth.user!.role == UserRole.admin &&
          location != '/admin' &&
          location != '/settings' &&
          !location.startsWith('/cargo/')) {
        return '/admin';
      }
      if (auth.user!.role == UserRole.user &&
          (location == '/admin' || location.startsWith('/admin'))) {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/', builder: (context, state) => const UserHomeScreen()),
      GoRoute(path: '/add', builder: (context, state) => const CargoAddScreen()),
      GoRoute(
        path: '/edit/:id',
        builder: (_, state) => CargoEditScreen(
          cargoId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(path: '/admin', builder: (context, state) => const AdminHomeScreen()),
      GoRoute(
        path: '/cargo/:id',
        builder: (_, state) => CargoDetailScreen(
          cargoId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
    ],
    errorBuilder: (_, state) => Scaffold(
      body: Center(child: Text('Хуудас олдсонгүй: ${state.uri.path}')),
    ),
  );
}
