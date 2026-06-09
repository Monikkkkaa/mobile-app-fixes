import '../config/app_config.dart';
import '../network/api_client.dart';

class AuthService {
  AuthService._();
  static final instance = AuthService._();

  String? _preAuthSessionId;
  String? _deviceId;
  String? _supertokensUserId;

  Future<void> sendOtp(String mobile) async {
    if (AppConfig.mockMode) { await _mockDelay(); return; }
    final res = await ApiClient.instance.post(
      '/api/v1/auth/signup/otp-send',
      {'identifier': mobile, 'identifier_type': 'mobile'},
    );
    _preAuthSessionId = res['pre_auth_session_id'] as String;
    _deviceId = res['device_id'] as String;
  }

  Future<void> sendEmailOtp(String email) async {
    if (AppConfig.mockMode) { await _mockDelay(); return; }
    final res = await ApiClient.instance.post(
      '/api/v1/auth/signup/otp-send',
      {'identifier': email, 'identifier_type': 'email'},
    );
    _preAuthSessionId = res['pre_auth_session_id'] as String;
    _deviceId = res['device_id'] as String;
  }

  Future<void> verifyOtp(String otp) async {
    if (AppConfig.mockMode) { await _mockDelay(); return; }
    final res = await ApiClient.instance.post(
      '/api/v1/auth/signup/otp-verify',
      {
        'pre_auth_session_id': _preAuthSessionId!,
        'device_id': _deviceId!,
        'otp': otp,
      },
    );
    _supertokensUserId = res['supertokens_user_id'] as String;
  }

  Future<Map<String, dynamic>> completeSignup({
    required String name,
    required String password,
    String roleId = '',
  }) async {
    if (AppConfig.mockMode) { await _mockDelay(); return {}; }
    return ApiClient.instance.post(
      '/api/v1/auth/signup/complete',
      {
        'supertokens_user_id': _supertokensUserId!,
        'name': name,
        'password': password,
        'role_id': roleId,
      },
    );
  }

  Future<void> _mockDelay() => Future.delayed(const Duration(milliseconds: 800));
}
