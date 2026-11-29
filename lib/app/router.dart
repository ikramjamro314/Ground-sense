import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/screens/operator_login_screen.dart';
import '../features/auth/screens/welcome_screen.dart';
import '../features/auth/viewmodels/auth_viewmodel.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/map/screens/map_screen.dart';
import '../features/onboarding/screens/onboarding_screen.dart';

/// Riverpod provider for GoRouter with strict authentication guard
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/welcome',
    refreshListenable: _AuthRouterNotifier(ref),
    redirect: (BuildContext context, GoRouterState state) {
      final auth = ref.read(authViewModelProvider);
      final isAuthenticated = auth.isAuthenticated;
      final location = state.matchedLocation;

      final isAuthFlow = location == '/welcome' ||
          location == '/login' ||
          location == '/operator-login' ||
          location == '/onboarding';

      // Strict constraint: unauthenticated user trying to access protected screens
      if (!isAuthenticated && !isAuthFlow) {
        return '/welcome';
      }

      // Authenticated user trying to access auth screens
      if (isAuthenticated &&
          (location == '/welcome' ||
              location == '/login' ||
              location == '/operator-login')) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (_, __) => const OperatorLoginScreen()),
      GoRoute(
        path: '/operator-login',
        builder: (_, __) => const OperatorLoginScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
      GoRoute(path: '/map', builder: (_, __) => const MapScreen()),
    ],
  );
});

class _AuthRouterNotifier extends ChangeNotifier {
  _AuthRouterNotifier(Ref ref) {
    ref.listen(authViewModelProvider, (_, __) {
      notifyListeners();
    });
  }
}

// Fallback router instance for non-Riverpod references
final router = GoRouter(
  initialLocation: '/welcome',
  routes: [
    GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
    GoRoute(path: '/login', builder: (_, __) => const OperatorLoginScreen()),
    GoRoute(
      path: '/operator-login',
      builder: (_, __) => const OperatorLoginScreen(),
    ),
    GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
    GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
    GoRoute(path: '/map', builder: (_, __) => const MapScreen()),
  ],
);
