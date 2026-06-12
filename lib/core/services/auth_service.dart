import '../config/app_config.dart';
import '../network/api_client.dart';

class AuthService {
  AuthService._();
  static final instance = AuthService._();

  String? _preAuthSessionId;
  String? _deviceId;

  String? accessToken;
  String? refreshToken;
  Map<String, dynamic>? currentUser;

  Future<void> sendOtp(String mobile) async {
    if (AppConfig.mockMode) {
      await Future.delayed(const Duration(milliseconds: 400));
      return;
    }
    final res = await ApiClient.instance.post(
      '/api/v1/auth/user/otp-send',
      {'identifier': mobile, 'identifier_type': 'mobile'},
    );
    _preAuthSessionId = res['pre_auth_session_id'] as String;
    _deviceId = res['device_id'] as String;
  }

  Future<void> sendEmailOtp(String email) async {
    if (AppConfig.mockMode) {
      await Future.delayed(const Duration(milliseconds: 400));
      return;
    }
    final res = await ApiClient.instance.post(
      '/api/v1/auth/user/otp-send',
      {'identifier': email, 'identifier_type': 'email'},
    );
    _preAuthSessionId = res['pre_auth_session_id'] as String;
    _deviceId = res['device_id'] as String;
  }

  Future<void> verifyOtp(String otp) async {
    if (AppConfig.mockMode) {
      await Future.delayed(const Duration(milliseconds: 400));
      accessToken = 'mock_access_token';
      refreshToken = 'mock_refresh_token';
      currentUser = {'name': 'Sunita Sharma'};
      return;
    }
    final res = await ApiClient.instance.post(
      '/api/v1/auth/user/otp-verify',
      {
        'pre_auth_session_id': _preAuthSessionId!,
        'device_id': _deviceId!,
        'otp': otp,
      },
    );
    accessToken = res['access_token'] as String?;
    refreshToken = res['refresh_token'] as String?;
    currentUser = res['user'] as Map<String, dynamic>?;
  }

  String get userName {
    if (currentUser == null) return '';
    final name = currentUser!['name'] ?? '';
    if (name.toString().isNotEmpty) return name.toString();
    final f = currentUser!['f_name'] ?? '';
    final l = currentUser!['l_name'] ?? '';
    return '$f $l'.trim();
  }

  Future<void> updateProfile(Map<String, dynamic> fields) async {
    if (AppConfig.mockMode) return;
    if (accessToken == null) return;
    await ApiClient.instance.put(
      '/api/v1/profile',
      fields,
      token: accessToken,
    );
  }
}
