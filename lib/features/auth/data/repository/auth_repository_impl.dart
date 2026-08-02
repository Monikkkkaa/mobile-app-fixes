import 'package:dio/dio.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/services/secure_token_store.dart';
import '../../domain/repository/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final Dio _dio;

  AuthRepositoryImpl(this._dio);

  @override
  Future<Map<String, dynamic>> sendOtp(String identifier, String identifierType) async {
    final response = await _dio.post(
      ApiEndpoints.sendOtp,
      data: {
        'identifier': identifier,
        'identifier_type': identifierType,
      },
    );
    // Returns pre_auth_session_id and device_id
    return response.data;
  }

  @override
  Future<void> verifyOtp({
    required String otp,
    required String preAuthSessionId,
    required String deviceId,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.verifyOtp,
      data: {
        'pre_auth_session_id': preAuthSessionId,
        'device_id': deviceId,
        'otp': otp,
      },
    );

    final accessToken = response.data['access_token'] as String?;
    final refreshToken = response.data['refresh_token'] as String?;
    final expiresAtStr = response.data['expires_at']?.toString();
    DateTime? expiresAt;
    if (expiresAtStr != null && expiresAtStr.isNotEmpty) {
      expiresAt = DateTime.tryParse(expiresAtStr);
    }

    await SecureTokenStore.instance.save(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
    );
  }
}
