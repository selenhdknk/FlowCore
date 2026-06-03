import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../repositories/providers.dart';

// Import Screens
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/auth/presentation/screens/forgot_password_screen.dart';
import '../features/auth/presentation/viewmodels/auth_viewmodel.dart';
import '../features/dashboard/presentation/screens/shell_screen.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/clients/presentation/screens/clients_screen.dart';
import '../features/clients/presentation/screens/client_details_screen.dart';
import '../features/projects/presentation/screens/projects_screen.dart';
import '../features/projects/presentation/screens/project_details_screen.dart';
import '../features/tasks/presentation/screens/tasks_screen.dart';
import '../features/payments/presentation/screens/payments_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';

// Navigator Keys for GoRouter Shell navigation
final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;
  RouterNotifier(this._ref) {
    _ref.listen(authStateChangesProvider, (_, __) => notifyListeners());
    _ref.listen(authViewModelProvider, (_, __) => notifyListeners());
  }
}

final routerNotifierProvider = Provider((ref) => RouterNotifier(ref));

final goRouterProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    refreshListenable: notifier,
    initialLocation: '/login',
    routes: [
      // Splash Screen Route
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      // Auth Screen Routes
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      // Nested Navigation Shell Route (Bottom Bar / Nav Rail)
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => ShellScreen(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/clients',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ClientsScreen(),
            ),
          ),
          GoRoute(
            path: '/projects',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ProjectsScreen(),
            ),
          ),
          GoRoute(
            path: '/tasks',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: TasksScreen(),
            ),
          ),
          GoRoute(
            path: '/payments',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PaymentsScreen(),
            ),
          ),
        ],
      ),

      // Profile & Settings Route
      GoRoute(
        path: '/profile',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ProfileScreen(),
      ),
      // Details screens (opened outside navigation shell to hide bottom bar)
      GoRoute(
        path: '/client-details/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ClientDetailsScreen(clientId: id);
        },
      ),
      GoRoute(
        path: '/project-details/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ProjectDetailsScreen(projectId: id);
        },
      ),
    ],

    // Global Redirection Guard
    redirect: (context, state) {
      final authState = ref.read(authStateChangesProvider);
      final authViewModelState = ref.read(authViewModelProvider);
      final authData = authState.value;
      final isLoggedIn = authData != null || authViewModelState.userModel != null;
      
      final goingToSplash = state.matchedLocation == '/splash';
      final goingToAuth = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/forgot-password';

      // While stream is loading, let it continue to splash (unless logged in)
      if (authState.isLoading && !isLoggedIn) return null;

      if (!isLoggedIn) {
        // If not logged in and not heading to auth screens, push to login
        if (!goingToAuth && !goingToSplash) {
          return '/login';
        }
      } else {
        // If logged in, prevent going back to auth screens
        if (goingToAuth || goingToSplash) {
          return '/dashboard';
        }
      }
      return null;
    },
  );
});
