import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repository/appointment_repository.dart';
import 'doctors_provider.dart'; // to share repository
import '../../../../core/utils/error_handler.dart';

class AppointmentsState {
  final bool isLoading;
  final bool isSubmitting;
  final String? error;
  final List<Map<String, dynamic>> myRequests;
  final Map<String, Map<String, dynamic>> requestDetails;

  AppointmentsState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.error,
    this.myRequests = const [],
    this.requestDetails = const {},
  });

  AppointmentsState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    String? error,
    List<Map<String, dynamic>>? myRequests,
    Map<String, Map<String, dynamic>>? requestDetails,
    bool clearError = false,
  }) {
    return AppointmentsState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : error ?? this.error,
      myRequests: myRequests ?? this.myRequests,
      requestDetails: requestDetails ?? this.requestDetails,
    );
  }
}

class AppointmentsNotifier extends StateNotifier<AppointmentsState> {
  final AppointmentRepository _repository;

  AppointmentsNotifier(this._repository) : super(AppointmentsState());

  Future<void> fetchMyRequests() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final requests = await _repository.getMyAppointmentRequests();
      state = state.copyWith(isLoading: false, myRequests: requests);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: ErrorHandler.getMessage(e));
    }
  }

  Future<void> fetchRequestDetails(String requestId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final details = await _repository.getAppointmentRequest(requestId);
      state = state.copyWith(
        isLoading: false,
        requestDetails: {
          ...state.requestDetails,
          requestId: details,
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: ErrorHandler.getMessage(e));
    }
  }

  Future<bool> submitRequest({
    required String patientId,
    required String doctorId,
    required String patientIssue,
    required String description,
    required String specialty,
    required String preferredDate,
    required String preferredTime,
    required String appointmentType,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.submitAppointmentRequest(
        patientId: patientId,
        doctorId: doctorId,
        patientIssue: patientIssue,
        description: description,
        specialty: specialty,
        preferredDate: preferredDate,
        preferredTime: preferredTime,
        appointmentType: appointmentType,
      );
      state = state.copyWith(isSubmitting: false);
      // Optional: refetch my requests to have the latest
      fetchMyRequests();
      return true;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: ErrorHandler.getMessage(e));
      return false;
    }
  }

  Future<bool> cancelRequest(String requestId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.cancelAppointmentRequest(requestId);
      state = state.copyWith(isLoading: false);
      // update details internally if needed or refetch
      fetchRequestDetails(requestId);
      fetchMyRequests();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: ErrorHandler.getMessage(e));
      return false;
    }
  }
}

final appointmentsProvider = StateNotifierProvider<AppointmentsNotifier, AppointmentsState>((ref) {
  final repository = ref.watch(appointmentRepositoryProvider);
  return AppointmentsNotifier(repository);
});
