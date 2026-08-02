

abstract class AuthRepository {
  Future<Map<String, dynamic>> sendOtp(String identifier, String identifierType);
  Future<void> verifyOtp({
    required String otp,
    required String preAuthSessionId,
    required String deviceId,
  });
  Future<Map<String, dynamic>> refreshToken(String refreshToken);
  Future<void> logout(String? accessToken);
}
