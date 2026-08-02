import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/health_services_api.dart';
import '../../domain/repository/family_repository.dart';
import '../../data/repository/family_repository_impl.dart';
import '../../../../core/utils/error_handler.dart';

class FamilyState {
  final bool isLoading;
  final String? error;
  final List<ServicePatientOption> members;

  FamilyState({
    this.isLoading = true,
    this.error,
    this.members = const [],
  });

  FamilyState copyWith({
    bool? isLoading,
    String? error,
    List<ServicePatientOption>? members,
    bool clearError = false,
  }) {
    return FamilyState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      members: members ?? this.members,
    );
  }
}

class FamilyNotifier extends StateNotifier<FamilyState> {
  final FamilyRepository _repository;

  FamilyNotifier(this._repository) : super(FamilyState()) {
    loadMembers();
  }

  Future<void> loadMembers() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final members = await _repository.getFamilyMembers();
      state = state.copyWith(isLoading: false, members: members);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: ErrorHandler.getMessage(e));
    }
  }
}

final familyRepositoryProvider = Provider<FamilyRepository>((ref) {
  return FamilyRepositoryImpl();
});

final familyProvider = StateNotifierProvider<FamilyNotifier, FamilyState>((ref) {
  final repository = ref.watch(familyRepositoryProvider);
  return FamilyNotifier(repository);
});
