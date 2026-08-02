import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repository/health_repository.dart';
import '../../data/repository/health_repository_impl.dart';
import '../../../../core/utils/error_handler.dart';

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepositoryImpl();
});

class CarePlanState {
  final bool isLoading;
  final String? error;
  final List<Map<String, dynamic>> carePlans;
  final List<Map<String, dynamic>> todayActions;
  final List<Map<String, dynamic>> observations;

  CarePlanState({
    this.isLoading = true,
    this.error,
    this.carePlans = const [],
    this.todayActions = const [],
    this.observations = const [],
  });

  CarePlanState copyWith({
    bool? isLoading,
    String? error,
    List<Map<String, dynamic>>? carePlans,
    List<Map<String, dynamic>>? todayActions,
    List<Map<String, dynamic>>? observations,
    bool clearError = false,
  }) {
    return CarePlanState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      carePlans: carePlans ?? this.carePlans,
      todayActions: todayActions ?? this.todayActions,
      observations: observations ?? this.observations,
    );
  }
}

class CarePlanNotifier extends StateNotifier<CarePlanState> {
  final HealthRepository _repository;

  CarePlanNotifier(this._repository) : super(CarePlanState());

  Future<void> fetchDashboardData() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final results = await Future.wait([
        _repository.getCarePlans(),
        _repository.getTodayActions(),
        _repository.getObservations(limit: 5),
      ]);
      state = state.copyWith(
        isLoading: false,
        carePlans: results[0],
        todayActions: results[1],
        observations: results[2],
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: ErrorHandler.getMessage(e));
    }
  }

  Future<void> logAction(
    String actionId, {
    required String status,
    String completionSource = 'patient_self_report',
    String? note,
    double? actualValue,
    String? actualUnit,
  }) async {
    await _repository.logAction(
      actionId,
      status: status,
      completionSource: completionSource,
      note: note,
      actualValue: actualValue,
      actualUnit: actualUnit,
    );
    // Refresh today's actions
    final actions = await _repository.getTodayActions();
    state = state.copyWith(todayActions: actions);
  }
}

final carePlanProvider = StateNotifierProvider<CarePlanNotifier, CarePlanState>((ref) {
  final repository = ref.watch(healthRepositoryProvider);
  return CarePlanNotifier(repository);
});
