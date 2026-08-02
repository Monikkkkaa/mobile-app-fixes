import 'package:dio/dio.dart';

abstract class AuthRepository {
  Future<Map<String, dynamic>> sendOtp(String identifier, String identifierType);
  Future<void> verifyOtp({
    required String otp,
    required String preAuthSessionId,
    required String deviceId,
  });
}
