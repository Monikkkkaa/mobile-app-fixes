import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repository/appointment_repository.dart';
import '../../data/repository/appointment_repository_impl.dart';
import '../../../../core/utils/error_handler.dart';

final appointmentRepositoryProvider = Provider<AppointmentRepository>((ref) {
  return AppointmentRepositoryImpl();
});

class DoctorsState {
  final bool isLoading;
  final String? error;
  final List<Map<String, dynamic>> doctors;
  final Map<String, Map<String, dynamic>> doctorDetails; // Cache for individual doctors

  DoctorsState({
    this.isLoading = false,
    this.error,
    this.doctors = const [],
    this.doctorDetails = const {},
  });

  DoctorsState copyWith({
    bool? isLoading,
    String? error,
    List<Map<String, dynamic>>? doctors,
    Map<String, Map<String, dynamic>>? doctorDetails,
    bool clearError = false,
  }) {
    return DoctorsState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      doctors: doctors ?? this.doctors,
      doctorDetails: doctorDetails ?? this.doctorDetails,
    );
  }
}

class DoctorsNotifier extends StateNotifier<DoctorsState> {
  final AppointmentRepository _repository;

  DoctorsNotifier(this._repository) : super(DoctorsState());

  Future<void> fetchDoctors({String? category, String? search}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final docs = await _repository.getDoctors(category: category, search: search);
      state = state.copyWith(isLoading: false, doctors: docs);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: ErrorHandler.getMessage(e));
    }
  }

  Future<void> fetchDoctorDetails(String doctorId) async {
    // Optional: avoid reloading if we just need it in cache and it's already there?
    // But usually we want fresh data.
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final details = await _repository.getDoctor(doctorId);
      state = state.copyWith(
        isLoading: false,
        doctorDetails: {
          ...state.doctorDetails,
          doctorId: details,
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: ErrorHandler.getMessage(e));
    }
  }
}

final doctorsProvider = StateNotifierProvider<DoctorsNotifier, DoctorsState>((ref) {
  final repository = ref.watch(appointmentRepositoryProvider);
  return DoctorsNotifier(repository);
});
