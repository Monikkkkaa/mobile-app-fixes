import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../services/health_services_api.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/auth/presentation/screens/verified_screen.dart';
import '../../features/auth/presentation/screens/complete_profile_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/appointments/presentation/screens/doctors_screen.dart';
import '../../features/appointments/presentation/screens/doctor_detail_screen.dart';
import '../../features/appointments/presentation/screens/doctor_appointment_request_screen.dart';
import '../../features/appointments/presentation/screens/appointment_detail_screen.dart';
import '../../features/services/presentation/screens/apps_screen.dart';
import '../../features/dashboard/presentation/screens/menu_screen.dart';
import '../../features/dashboard/presentation/screens/help_and_support_screen.dart';
import '../../features/dashboard/presentation/screens/membership_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/notifications/presentation/screens/notification_screen.dart';
import '../../features/health/presentation/screens/care_plan_screen.dart';
import '../../features/services/presentation/screens/wearables_screen.dart';
import '../../features/services/presentation/screens/service_detail_screen.dart';
import '../../features/services/presentation/screens/service_requests_screen.dart';
import '../../features/health/presentation/screens/medications_screen.dart';
import '../../features/health/presentation/screens/medical_records_vault_screen.dart';
import '../../features/profile/presentation/screens/family_members_screen.dart';
import '../../features/ai/presentation/screens/ai_health_analysis_screen.dart';
import '../widgets/app_shell.dart';
import '../../features/auth/presentation/provider/auth_provider.dart';
import 'route_names.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final isInitialized = ref.watch(authProvider.select((s) => s.isInitialized));
  final isAuthenticated = ref.watch(authProvider.select((s) => s.isAuthenticated));

  return GoRouter(
    initialLocation: isInitialized && isAuthenticated ? RouteNames.dashboard : RouteNames.login,
    redirect: (context, state) {
      if (!isInitialized) return null;

      final path = state.uri.toString();
      
      final isAuthScreen = path == RouteNames.login || path == RouteNames.otp;

      if (!isAuthenticated && !isAuthScreen) {
        return RouteNames.login;
      }

      if (isAuthenticated && isAuthScreen) {
        return RouteNames.dashboard;
      }

      return null;
    },
    routes: [

      GoRoute(
        path: RouteNames.serviceDetail,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return ServiceDetailScreen(
            serviceId: extra['serviceId'] ?? '',
            title: extra['title'] ?? '',
            subtitle: extra['subtitle'] ?? '',
            category: extra['category'] ?? '',
            badge: extra['badge'] ?? '',
            heroLabel: extra['heroLabel'] ?? '',
            icon: extra['icon'],
            color: extra['color'] ?? const Color(0xFF4B1FBF),
            tint: extra['tint'] ?? const Color(0xFF4B1FBF).withOpacity(0.1),
            priceLabel: extra['priceLabel'] ?? '',
            durationLabel: extra['durationLabel'] ?? '',
            description: extra['description'] ?? '',
            highlights: (extra['highlights'] as List?)?.cast<String>() ?? const [],
            deliveryModes: (extra['deliveryModes'] as List?)?.cast<String>() ?? const [],
            preparationInstructions: extra['preparationInstructions'] as String? ?? '',
            imageUrl: extra['imageUrl'] ?? '',
            media: (extra['media'] as List?)?.cast<ServiceMediaItem>() ?? const [],
          );
        },
      ),
      GoRoute(
        path: RouteNames.serviceRequests,
        builder: (context, state) => const ServiceRequestsScreen(),
      ),
      GoRoute(
        path: RouteNames.login,
        builder: (context, state) {
          final fromInvite = state.extra as bool? ?? false;
          return SignInScreen(fromInvite: fromInvite);
        },
      ),
      GoRoute(
        path: RouteNames.welcome,
        builder: (context, state) => const WelcomeScreen(),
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
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.dashboard,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.doctors,
                builder: (context, state) => const DoctorsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.services,
                builder: (context, state) => const AppsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.menu,
                builder: (context, state) => const MenuScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.doctorDetail,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final doctorId = extra['doctorId'] as String?;
          final doctor = extra['doctor'] as Map<String, dynamic>?;
          return DoctorDetailScreen(doctorId: doctorId ?? '', doctor: doctor);
        },
      ),
      GoRoute(
        path: RouteNames.doctorAppointmentRequest,
        builder: (context, state) {
          final doctor = state.extra as Map<String, dynamic>? ?? {};
          return DoctorAppointmentRequestScreen(doctor: doctor);
        },
      ),
      GoRoute(
        path: RouteNames.appointmentDetail,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final requestId = extra['requestId'] as String?;
          final doctorName = extra['doctorName'] as String?;
          return AppointmentDetailScreen(requestId: requestId ?? '', doctorName: doctorName ?? '');
        },
      ),
      GoRoute(
        path: RouteNames.profile,
        pageBuilder: (context, state) => _fadePage(state, const ProfileDetailScreen()),
      ),
      GoRoute(
        path: RouteNames.notifications,
        pageBuilder: (context, state) => _fadePage(state, const NotificationScreen()),
      ),
      GoRoute(
        path: RouteNames.carePlan,
        pageBuilder: (context, state) => _fadePage(state, const CarePlanScreen()),
      ),
      GoRoute(
        path: RouteNames.wearables,
        pageBuilder: (context, state) => _fadePage(state, const WearablesScreen()),
      ),
      GoRoute(
        path: RouteNames.medications,
        pageBuilder: (context, state) => _fadePage(state, const MedicationsScreen()),
      ),
      GoRoute(
        path: RouteNames.medicalRecordsVault,
        pageBuilder: (context, state) => _fadePage(state, const MedicalRecordsVaultScreen()),
      ),
      GoRoute(
        path: RouteNames.familyMembers,
        pageBuilder: (context, state) => _fadePage(state, const FamilyMembersScreen()),
      ),
      GoRoute(
        path: RouteNames.aiHealthAnalysis,
        pageBuilder: (context, state) => _fadePage(state, const AiHealthAnalysisScreen()),
      ),
      GoRoute(
        path: RouteNames.support,
        pageBuilder: (context, state) => _fadePage(state, const HelpAndSupportScreen()),
      ),
      GoRoute(
        path: RouteNames.membership,
        pageBuilder: (context, state) => _fadePage(state, const MembershipScreen()),
      ),
      GoRoute(
        path: RouteNames.chat,
        pageBuilder: (context, state) => _fadePage(state, const ComingSoonChatScreen()),
      ),
    ],
  );
});

CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 150),
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}
