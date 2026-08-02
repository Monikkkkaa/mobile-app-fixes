import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/health_services_api.dart';
import '../../data/repository/dashboard_repository_impl.dart';
import '../../domain/repository/dashboard_repository.dart';
import '../../../../core/utils/error_handler.dart';

class DashboardState {
  final bool isLoading;
  final String? error;
  final List<HealthServiceItem> services;
  final Map<String, dynamic> profile;

  DashboardState({
    this.isLoading = true,
    this.error,
    this.services = const [],
    this.profile = const {},
  });

  DashboardState copyWith({
    bool? isLoading,
    String? error,
    List<HealthServiceItem>? services,
    Map<String, dynamic>? profile,
    bool clearError = false,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      services: services ?? this.services,
      profile: profile ?? this.profile,
    );
  }
}

class DashboardNotifier extends StateNotifier<DashboardState> {
  final DashboardRepository _repository;

  DashboardNotifier(this._repository) : super(DashboardState()) {
    loadDashboardData();
  }

  Future<void> loadDashboardData() async {
    state = state.copyWith(isLoading: true, clearError: true);

    Map<String, dynamic> profile = {};
    List<HealthServiceItem> services = const [];
    String? errorMsg;

    try {
      profile = Map<String, dynamic>.from(await AuthService.instance.getProfile());
    } catch (e) {
      errorMsg = ErrorHandler.getMessage(e);
    }

    try {
      services = await _repository.getFeaturedServices();
    } catch (e) {
      errorMsg ??= ErrorHandler.getMessage(e);
    }

    if (mounted) {
      state = state.copyWith(
        isLoading: false,
        profile: profile,
        services: services,
        error: errorMsg,
      );
    }
  }
}

final Provider<DashboardRepository> dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl();
});

final StateNotifierProvider<DashboardNotifier, DashboardState> dashboardProvider =
    StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
  final repository = ref.watch(dashboardRepositoryProvider);
  return DashboardNotifier(repository);
});
