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

  Future<Map<String, dynamic>> getProfile() async {
    if (AppConfig.mockMode) {
      await Future.delayed(const Duration(milliseconds: 400));
      final data = _mockProfile();
      currentUser = data;
      return data;
    }
    if (accessToken == null) {
      throw const ApiException(401, 'Not authenticated');
    }
    final res = await ApiClient.instance.get(
      '/api/v1/profile',
      token: accessToken,
    );
    final data = res['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(0, 'Invalid profile response');
    }
    currentUser = data;
    return data;
  }

  String? profilePhotoUrl(Map<String, dynamic> profile) {
    final photo = profile['profile_photo'] as String?;
    if (photo == null || photo.isEmpty) return null;
    if (photo.startsWith('http')) return photo;
    return '${AppConfig.baseUrl}$photo';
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

  static Map<String, dynamic> _mockProfile() => {
        'id': '86346539-a4c0-4682-9081-0815cadbe46f',
        'f_name': 'test',
        'l_name': 'test name',
        'full_name': '',
        'email': 'child2@sharklasers.com',
        'mobile': '+912323232323',
        'dob': '2026-06-10',
        'address': 'asdadadas',
        'profile_photo': '/upload/1781293574555020000_upload.png',
        'gender': 'Male',
        'marital_status': 'Widowed',
        'nationality': 'Other',
        'blood_group': 'B+',
        'aadhaar': '343434343434',
        'occupation': 'zsxczxc',
        'preferred_language': 'asdasda',
        'communication_method': ['Call', 'Email'],
        'alternate_mobile': '+912334455643',
        'roles': 'USER',
        'invitation_status': 'accepted',
        'status': 'pending_verification',
        'create_by': '4f133a90-703d-410b-aa7d-e39e1d2657cb',
        'children_count': 0,
        'created_at': '2026-06-13T01:17:44+05:30',
        'parent_user_id': '4f133a90-703d-410b-aa7d-e39e1d2657cb',
        'children': <dynamic>[],
      };
}
