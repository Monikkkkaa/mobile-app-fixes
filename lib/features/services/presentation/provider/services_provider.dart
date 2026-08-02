import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/health_services_api.dart';
import '../../domain/repository/services_repository.dart';
import '../../data/repository/services_repository_impl.dart';
import '../../../../core/utils/error_handler.dart';

final servicesRepositoryProvider = Provider<ServicesRepository>((ref) {
  return ServicesRepositoryImpl();
});

class ServicesState {
  final bool isLoading;
  final String? error;
  final List<HealthServiceItem> services;
  final Map<String, HealthServiceDetail> serviceDetails;

  ServicesState({
    this.isLoading = false,
    this.error,
    this.services = const [],
    this.serviceDetails = const {},
  });

  ServicesState copyWith({
    bool? isLoading,
    String? error,
    List<HealthServiceItem>? services,
    Map<String, HealthServiceDetail>? serviceDetails,
  }) {
    return ServicesState(
      isLoading: isLoading ?? this.isLoading,
      error: error, // Can be null to clear
      services: services ?? this.services,
      serviceDetails: serviceDetails ?? this.serviceDetails,
    );
  }
}

class ServicesNotifier extends StateNotifier<ServicesState> {
  final ServicesRepository repository;

  ServicesNotifier(this.repository) : super(ServicesState());

  Future<void> fetchServices({String? type, String status = 'active'}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await repository.listServices(type: type, status: status);
      state = state.copyWith(isLoading: false, services: list);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getMessage(e),
      );
    }
  }

  Future<void> fetchServiceDetail(String id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final detail = await repository.getService(id);
      final map = Map<String, HealthServiceDetail>.from(state.serviceDetails);
      map[id] = detail;
      state = state.copyWith(isLoading: false, serviceDetails: map);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getMessage(e),
      );
    }
  }
}

final servicesProvider = StateNotifierProvider<ServicesNotifier, ServicesState>((ref) {
  return ServicesNotifier(ref.watch(servicesRepositoryProvider));
});

class ServiceRequestsState {
  final bool isLoading;
  final String? error;
  final List<ServiceRequestItem> requests;
  final Map<String, ServiceRequestDetail> requestDetails;

  ServiceRequestsState({
    this.isLoading = false,
    this.error,
    this.requests = const [],
    this.requestDetails = const {},
  });

  ServiceRequestsState copyWith({
    bool? isLoading,
    String? error,
    List<ServiceRequestItem>? requests,
    Map<String, ServiceRequestDetail>? requestDetails,
  }) {
    return ServiceRequestsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      requests: requests ?? this.requests,
      requestDetails: requestDetails ?? this.requestDetails,
    );
  }
}

class ServiceRequestsNotifier extends StateNotifier<ServiceRequestsState> {
  final ServicesRepository repository;

  ServiceRequestsNotifier(this.repository) : super(ServiceRequestsState());

  Future<void> fetchRequests() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await repository.listMyRequests();
      state = state.copyWith(isLoading: false, requests: list);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getMessage(e),
      );
    }
  }

  Future<void> fetchRequestDetail(String id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final detail = await repository.getMyRequest(id);
      final map = Map<String, ServiceRequestDetail>.from(state.requestDetails);
      map[id] = detail;
      state = state.copyWith(isLoading: false, requestDetails: map);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getMessage(e),
      );
    }
  }
}

final serviceRequestsProvider = StateNotifierProvider<ServiceRequestsNotifier, ServiceRequestsState>((ref) {
  return ServiceRequestsNotifier(ref.watch(servicesRepositoryProvider));
});
