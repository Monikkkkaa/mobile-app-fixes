import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/repository/user_repository.dart';
import '../../data/repository/user_repository_impl.dart';
import '../../../../core/utils/error_handler.dart';

final userRepositoryProvider = Provider<UserRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return UserRepositoryImpl(dio);
});

class UserState {
  final bool isLoading;
  final String? error;
  final Map<String, dynamic>? profile;

  UserState({this.isLoading = false, this.error, this.profile});

  UserState copyWith({bool? isLoading, String? error, Map<String, dynamic>? profile}) {
    return UserState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      profile: profile ?? this.profile,
    );
  }
}

class UserNotifier extends StateNotifier<UserState> {
  final UserRepository _repository;

  UserNotifier(this._repository) : super(UserState());

  Future<void> fetchProfile() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _repository.getProfile();
      state = state.copyWith(isLoading: false, profile: data);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: ErrorHandler.getMessage(e));
    }
  }

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final updated = await _repository.updateProfile(data);
      state = state.copyWith(isLoading: false, profile: updated);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: ErrorHandler.getMessage(e));
      return false;
    }
  }
}

final userProvider = StateNotifierProvider<UserNotifier, UserState>((ref) {
  return UserNotifier(ref.watch(userRepositoryProvider));
});
