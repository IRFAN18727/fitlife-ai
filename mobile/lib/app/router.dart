import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/shared_placeholder/module_placeholder_screen.dart';
import '../shared/widgets/app_scaffold.dart';
import '../shared/widgets/status_views.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final listenable = ref.watch(authRouterListenableProvider);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: listenable,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final loc = state.matchedLocation;

      if (authState.status == AuthStatus.initializing) {
        return loc == '/splash' ? null : '/splash';
      }
      if (authState.status == AuthStatus.unauthenticated) {
        return (loc == '/login' || loc == '/register') ? null : '/login';
      }
      if (authState.status == AuthStatus.needsOnboarding) {
        return loc == '/onboarding' ? null : '/onboarding';
      }
      if (loc == '/login' || loc == '/register' || loc == '/onboarding' || loc == '/splash') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const Scaffold(
          body: LoadingStateView(message: 'Restoring your FitLife AI session...'),
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/nutrition',
                builder: (context, state) => const ModulePlaceholderScreen(
                  icon: Icons.restaurant_menu_rounded,
                  title: 'Indian Nutrition Engine',
                  description:
                      'ICMR-NIN food search, raw/cooked distinction, and recipe calculator arrive in Stage 3.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/workout',
                builder: (context, state) => const ModulePlaceholderScreen(
                  icon: Icons.fitness_center_rounded,
                  title: 'Smart Workout Engine',
                  description:
                      'Anatomy-mapped splits (2–6 days), exercise alternatives, and set logging arrive in Stage 5.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/coach',
                builder: (context, state) => const ModulePlaceholderScreen(
                  icon: Icons.auto_awesome_rounded,
                  title: 'AI Personal Fitness Coach',
                  description:
                      'Multilingual Gemini coach with deterministic fallback arrives in Stage 6.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
