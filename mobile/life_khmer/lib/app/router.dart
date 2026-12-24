import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/appointment/presentation/appointment_screen.dart';
import '../../features/authentication/domain/auth_state.dart';
import '../../features/authentication/presentation/auth_controller.dart';
import '../../features/authentication/presentation/auth_required_screen.dart';
import '../../features/authentication/presentation/forgot_password_screen.dart';
import '../../features/authentication/presentation/login_screen.dart';
import '../../features/authentication/presentation/onboarding_screen.dart';
import '../../features/authentication/presentation/register_screen.dart';
import '../../features/authentication/presentation/reset_password_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/family/presentation/family_member_detail_screen.dart';
import '../../features/family/presentation/family_member_form_screen.dart';
import '../../features/family/presentation/family_screen.dart';
import '../../features/health/presentation/add_measurement_screen.dart';
import '../../features/health/presentation/health_screen.dart';
import '../../features/medication/presentation/medication_screen.dart';
import '../../features/nutrition/presentation/add_meal_screen.dart';
import '../../features/nutrition/presentation/custom_meal_screen.dart';
import '../../features/nutrition/presentation/food_catalog_screen.dart';
import '../../features/nutrition/presentation/food_detail_screen.dart';
import '../../features/nutrition/presentation/nutrition_diary_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/scan/presentation/scan_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/symptoms/presentation/symptom_screen.dart';
import 'navigation/app_shell.dart';
import 'navigation/auth_gate_service.dart';

class _RouterRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

bool _isProtectedPath(String path) {
  if (path == '/health' || path.startsWith('/health/')) return true;
  if (path == '/scan' || path.startsWith('/scan/')) return true;
  if (path == '/medications' || path.startsWith('/medications/')) return true;
  if (path == '/appointments' || path.startsWith('/appointments/')) return true;
  if (path == '/symptoms' || path.startsWith('/symptoms/')) return true;
  if (path == '/profile/edit') return true;
  if (path == '/nutrition/diary') return true;
  if (path == '/nutrition/add') return true;
  if (path == '/family' || path.startsWith('/family/')) return true;
  if (RegExp(r'^/nutrition/foods/[^/]+/add$').hasMatch(path)) return true;
  return false;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(authControllerProvider, (_, _) => refresh.ping());

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final gate = ref.read(authGateServiceProvider);
      final path = state.uri.path;
      final target = state.uri.toString();

      if (auth.isInitializing) return null;

      if (auth.status == AuthStatus.authenticated) {
        const authOnlyPages = {
          '/onboarding',
          '/login',
          '/register',
          '/forgot-password',
          '/reset-password',
          '/auth-required',
        };
        if (authOnlyPages.contains(path)) {
          final pending = gate.consume();
          return pending ?? '/';
        }
        return null;
      }

      if (auth.status == AuthStatus.unauthenticated) {
        const allowedPages = {
          '/onboarding',
          '/login',
          '/register',
          '/forgot-password',
          '/reset-password',
        };
        if (path == '/onboarding' && auth.seenOnboarding) return '/login';
        if (!auth.seenOnboarding && path != '/onboarding') {
          return '/onboarding';
        }
        if (!allowedPages.contains(path)) return '/login';
        return null;
      }

      // Guest mode.
      const guestAllowedPages = {
        '/',
        '/login',
        '/register',
        '/forgot-password',
        '/reset-password',
        '/auth-required',
        '/profile',
        '/settings',
        '/nutrition',
        '/nutrition/catalog',
      };
      final isCatalogDetail = RegExp(r'^/nutrition/foods/[^/]+$')
          .hasMatch(path);
      if (path == '/onboarding') return '/';
      if (_isProtectedPath(path)) {
        gate.request(target);
        return '/auth-required';
      }
      if (guestAllowedPages.contains(path) || isCatalogDetail) {
        return null;
      }
      return '/';
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/auth-required',
        builder: (context, state) => const AuthRequiredScreen(),
      ),
      GoRoute(
        path: '/health/add',
        builder: (context, state) => const AddMeasurementScreen(),
      ),
      GoRoute(
        path: '/family',
        builder: (context, state) => const FamilyScreen(),
        routes: [
          GoRoute(
            path: 'add',
            builder: (context, state) => const FamilyMemberFormScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) =>
                FamilyMemberDetailScreen(memberId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) => FamilyMemberFormScreen(
                  memberId: state.pathParameters['id']!,
                ),
              ),
              GoRoute(
                path: 'measurements/add',
                builder: (context, state) => AddMeasurementScreen(
                  familyMemberId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/medications',
        builder: (context, state) => const MedicationScreen(),
      ),
      GoRoute(
        path: '/appointments',
        builder: (context, state) => const AppointmentScreen(),
      ),
      GoRoute(
        path: '/symptoms',
        builder: (context, state) => const SymptomScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/health',
                builder: (context, state) => const HealthScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/nutrition',
                builder: (context, state) => const NutritionRootScreen(),
                routes: [
                  GoRoute(
                    path: 'catalog',
                    builder: (context, state) => const FoodCatalogScreen(),
                  ),
                  GoRoute(
                    path: 'diary',
                    builder: (context, state) => const NutritionDiaryScreen(),
                  ),
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => const CustomMealScreen(),
                  ),
                  GoRoute(
                    path: 'foods/:id',
                    builder: (context, state) =>
                        FoodDetailScreen(foodId: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'add',
                        builder: (context, state) =>
                            AddMealScreen(foodId: state.pathParameters['id']!),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/scan',
                builder: (context, state) => const ScanScreen(),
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

  ref.onDispose(() {
    refresh.dispose();
    router.dispose();
  });
  return router;
});
