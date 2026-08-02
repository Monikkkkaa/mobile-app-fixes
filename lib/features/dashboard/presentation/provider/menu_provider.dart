import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/health_services_api.dart';
import '../../data/repository/menu_repository_impl.dart';
import '../../domain/repository/menu_repository.dart';
import '../../../../core/utils/error_handler.dart';

class MenuState {
  final bool isLoading;
  final String? error;
  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>> latestVitals;
  final List<Map<String, dynamic>> carePlans;
  final List<Map<String, dynamic>> careActions;
  final List<ServiceRequestItem> serviceRequests;
  final List<Map<String, dynamic>> appointmentRequests;
  final List<ServicePatientOption> members;

  MenuState({
    this.isLoading = true,
    this.error,
    this.profile = const {},
    this.latestVitals = const [],
    this.carePlans = const [],
    this.careActions = const [],
    this.serviceRequests = const [],
    this.appointmentRequests = const [],
    this.members = const [],
  });

  MenuState copyWith({
    bool? isLoading,
    String? error,
    Map<String, dynamic>? profile,
    List<Map<String, dynamic>>? latestVitals,
    List<Map<String, dynamic>>? carePlans,
    List<Map<String, dynamic>>? careActions,
    List<ServiceRequestItem>? serviceRequests,
    List<Map<String, dynamic>>? appointmentRequests,
    List<ServicePatientOption>? members,
    bool clearError = false,
  }) {
    return MenuState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      profile: profile ?? this.profile,
      latestVitals: latestVitals ?? this.latestVitals,
      carePlans: carePlans ?? this.carePlans,
      careActions: careActions ?? this.careActions,
      serviceRequests: serviceRequests ?? this.serviceRequests,
      appointmentRequests: appointmentRequests ?? this.appointmentRequests,
      members: members ?? this.members,
    );
  }
}

class MenuNotifier extends StateNotifier<MenuState> {
  final MenuRepository _repository;

  MenuNotifier(this._repository) : super(MenuState()) {
    loadMenuData();
  }

  Future<void> loadMenuData() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final results = await Future.wait([
        _safeLoad(_repository.getProfile),
        _safeLoad(_repository.getLatestVitals),
        _safeLoad(_repository.getCarePlans),
        _safeLoad(_repository.getTodayActions),
        _safeLoad(_repository.getMyRequests),
        _safeLoad(_repository.getAppointmentRequests),
        _safeLoad(_repository.getFamilyMembers),
      ]);

      state = state.copyWith(
        isLoading: false,
        profile: results[0] as Map<String, dynamic>? ?? {},
        latestVitals: results[1] as List<Map<String, dynamic>>? ?? [],
        carePlans: results[2] as List<Map<String, dynamic>>? ?? [],
        careActions: results[3] as List<Map<String, dynamic>>? ?? [],
        serviceRequests: results[4] as List<ServiceRequestItem>? ?? [],
        appointmentRequests: results[5] as List<Map<String, dynamic>>? ?? [],
        members: results[6] as List<ServicePatientOption>? ?? [],
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getMessage(e),
      );
    }
  }

  Future<Object?> _safeLoad(Future<Object?> Function() load) async {
    try {
      return await load();
    } catch (_) {
      return null;
    }
  }
}

final menuRepositoryProvider = Provider<MenuRepository>((ref) {
  return MenuRepositoryImpl();
});

final menuProvider = StateNotifierProvider<MenuNotifier, MenuState>((ref) {
  final repository = ref.watch(menuRepositoryProvider);
  return MenuNotifier(repository);
});
