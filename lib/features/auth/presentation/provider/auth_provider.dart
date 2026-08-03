import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/secure_token_store.dart';
import '../../data/repository/auth_repository_impl.dart';
import '../../domain/repository/auth_repository.dart';

final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>((ref) {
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

  Future<bool>? _refreshInFlight;

  // Refreshes the token and updates memory + secure storage.
  // Returns true if successful. Uses a mutex to prevent parallel refresh calls.
  Future<bool> refreshToken() {
    return _refreshInFlight ??= _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
  }

  Future<bool> _performRefresh() async {
    final currentRefresh = state.refreshToken;
    if (currentRefresh == null || currentRefresh.isEmpty) {
      await logout();
      return false;
    }
    
    try {
      final res = await _repository.refreshToken(currentRefresh);
      
      final newAccessToken = res['access_token'] as String?;
      final newRefreshToken = res['refresh_token'] as String? ?? currentRefresh;
      final expiresAtStr = res['expires_at']?.toString();
      DateTime? newExpiresAt;
      if (expiresAtStr != null && expiresAtStr.isNotEmpty) {
        newExpiresAt = DateTime.tryParse(expiresAtStr);
      }

      await SecureTokenStore.instance.save(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
        expiresAt: newExpiresAt,
      );

      state = state.copyWith(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
        expiresAt: newExpiresAt,
      );
      return true;
    } catch (e) {
      // The wearables background isolate runs its own copy of services and
      // may have rotated the token from under us. Re-read storage once before
      // concluding the session is dead.
      final stored = await SecureTokenStore.instance.read();
      final rotated = stored.refreshToken;
      if (rotated != null && rotated.isNotEmpty && rotated != currentRefresh) {
        try {
          final res = await _repository.refreshToken(rotated);
          
          final newAccessToken = res['access_token'] as String?;
          final newRefreshToken = res['refresh_token'] as String? ?? rotated;
          final expiresAtStr = res['expires_at']?.toString();
          DateTime? newExpiresAt;
          if (expiresAtStr != null && expiresAtStr.isNotEmpty) {
            newExpiresAt = DateTime.tryParse(expiresAtStr);
          }

          await SecureTokenStore.instance.save(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
            expiresAt: newExpiresAt,
          );

          state = state.copyWith(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
            expiresAt: newExpiresAt,
          );
          return true;
        } catch (_) {}
      }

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
      String errorMessage = e.toString();
      if (e is DioException) {
        final data = e.response?.data;
        if (data is Map<String, dynamic>) {
          errorMessage = data['error']?['message']?.toString() ??
                         data['message']?.toString() ?? 
                         e.message ?? 'Network error occurred';
        } else {
          errorMessage = e.message ?? 'Network error occurred';
        }
      }
      state = state.copyWith(isLoading: false, error: errorMessage);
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
      String errorMessage = 'Invalid or expired OTP';
      if (e is DioException) {
        final data = e.response?.data;
        if (data is Map<String, dynamic>) {
          errorMessage = data['error']?['message']?.toString() ??
                         data['message']?.toString() ?? 
                         e.message ?? 'Invalid or expired OTP';
        } else {
          errorMessage = e.message ?? 'Invalid or expired OTP';
        }
      }
      state = state.copyWith(isLoading: false, error: errorMessage);
      return false;
    }
  }
}

final StateNotifierProvider<AuthNotifier, AuthState> authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthNotifier(repository);
});
