import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/secure_token_store.dart';
import '../../data/repository/auth_repository_impl.dart';
import '../../domain/repository/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return AuthRepositoryImpl(dio);
});

class AuthState {
  final bool isLoading;
  final bool isInitialized;
  final String? error;
  final String? preAuthSessionId;
  final String? deviceId;
  final String? accessToken;
  final String? refreshToken;
  final DateTime? expiresAt;

  AuthState({
    this.isLoading = false,
    this.isInitialized = false,
    this.error,
    this.preAuthSessionId,
    this.deviceId,
    this.accessToken,
    this.refreshToken,
    this.expiresAt,
  });

  bool get isAuthenticated => accessToken != null && accessToken!.isNotEmpty;

  AuthState copyWith({
    bool? isLoading,
    bool? isInitialized,
    String? error,
    String? preAuthSessionId,
    String? deviceId,
    String? accessToken,
    String? refreshToken,
    DateTime? expiresAt,
    bool clearError = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isInitialized: isInitialized ?? this.isInitialized,
      error: clearError ? null : (error ?? this.error),
      preAuthSessionId: preAuthSessionId ?? this.preAuthSessionId,
      deviceId: deviceId ?? this.deviceId,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(AuthState()) {
    initSession();
  }

  Future<void> initSession() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final session = await SecureTokenStore.instance.read();
    state = state.copyWith(
      isLoading: false,
      isInitialized: true,
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      expiresAt: session.expiresAt,
    );
  }

  Future<void> logout() async {
    await SecureTokenStore.instance.clear();
    state = AuthState(isInitialized: true); // Reset state completely
  }

  // Refreshes the token and updates memory + secure storage.
  // Returns true if successful.
  Future<bool> refreshToken() async {
    // Basic implementation placeholder - you should call your actual refresh API here
    // For now we'll just clear session if this fails.
    if (state.refreshToken == null) {
      await logout();
      return false;
    }
    
    try {
      // TODO: Replace with actual backend call when refresh endpoint is available
      // Example: final response = await _repository.refreshToken(state.refreshToken!);
      // For now, since we don't have the API, we assume failure so it logs out.
      await logout();
      return false;
    } catch (e) {
      await logout();
      return false;
    }
  }

  Future<bool> sendOtp(String identifier, String identifierType) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _repository.sendOtp(identifier, identifierType);
      state = state.copyWith(
        isLoading: false,
        preAuthSessionId: data['pre_auth_session_id'],
        deviceId: data['device_id'],
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> verifyOtp(String otp) async {
    if (state.preAuthSessionId == null || state.deviceId == null) {
      state = state.copyWith(error: 'Missing session details. Please request OTP again.');
      return false;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.verifyOtp(
        otp: otp,
        preAuthSessionId: state.preAuthSessionId!,
        deviceId: state.deviceId!,
      );
      // Wait a moment for secure storage to be updated by the repository
      final session = await SecureTokenStore.instance.read();
      state = state.copyWith(
        isLoading: false,
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
        expiresAt: session.expiresAt,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthNotifier(repository);
});
