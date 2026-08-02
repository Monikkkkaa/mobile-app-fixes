import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/auth/presentation/screens/verified_screen.dart';
import '../../features/auth/presentation/screens/complete_profile_screen.dart';
import '../../screens/dashboard_screen.dart';
import '../../features/auth/presentation/provider/auth_provider.dart';
import 'route_names.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: authState.isInitialized && authState.isAuthenticated ? RouteNames.dashboard : RouteNames.login,
    redirect: (context, state) {
      if (!authState.isInitialized) return null;

      final isAuth = authState.isAuthenticated;
      final path = state.uri.toString();
      
      final isAuthScreen = path == RouteNames.login || path == RouteNames.otp;

      if (!isAuth && !isAuthScreen) {
        return RouteNames.login;
      }

      if (isAuth && isAuthScreen) {
        return RouteNames.dashboard;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RouteNames.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: RouteNames.login,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: RouteNames.otp,
        builder: (context, state) {
          final phone = state.extra as String? ?? '';
          return OtpScreen(phoneNumber: phone);
        },
      ),
      GoRoute(
        path: RouteNames.verified,
        builder: (context, state) => const VerifiedScreen(),
      ),
      GoRoute(
        path: RouteNames.completeProfile,
        builder: (context, state) => const CompleteProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.dashboard,
        builder: (context, state) => const DashboardScreen(),
      ),
    ],
  );
});
