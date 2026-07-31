import '../config/app_config.dart';
import '../network/api_client.dart';
import 'secure_token_store.dart';

class AuthService {
  AuthService._();
  static final instance = AuthService._();
  static const useMockAuth = bool.fromEnvironment('USE_MOCK_AUTH');

  String? _preAuthSessionId;
  String? _deviceId;

  String? accessToken;
  String? refreshToken;
  DateTime? expiresAt;
  Map<String, dynamic>? currentUser;

  /// Invitation token from the deep-link URL, set before auth begins.
  String? invitationToken;

  /// Care manager name from the invitation deep link (e.g. "Dr. Priya Nair").
  String? invitedBy;

  /// Family plan name from the invitation deep link (e.g. "Sharma family").
  String? invitationFamilyName;

  Future<void> sendOtp(String mobile) async {
    if (useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      _preAuthSessionId = 'mock-pre-auth-session';
      _deviceId = 'mock-device';
      return;
    }

    final body = <String, dynamic>{
      'identifier': mobile,
      'identifier_type': 'mobile',
    };
    final res = await ApiClient.instance.post(
      '/api/v1/auth/user/otp-send',
      body,
    );
    _preAuthSessionId = res['pre_auth_session_id'] as String;
    _deviceId = res['device_id'] as String;
  }

  Future<void> sendEmailOtp(String email) async {
    if (useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      _preAuthSessionId = 'mock-pre-auth-session';
      _deviceId = 'mock-device';
      return;
    }

    final body = <String, dynamic>{
      'identifier': email,
      'identifier_type': 'email',
    };
    final res = await ApiClient.instance.post(
      '/api/v1/auth/user/otp-send',
      body,
    );
    _preAuthSessionId = res['pre_auth_session_id'] as String;
    _deviceId = res['device_id'] as String;
  }

  Future<void> verifyOtp(String otp) async {
    if (useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      accessToken = 'mock-access-token';
      refreshToken = 'mock-refresh-token';
      currentUser = {
        'id': 'mock-user',
        'name': 'Mock User',
        'f_name': 'Mock',
        'l_name': 'User',
      };
      return;
    }

    final body = <String, dynamic>{
      'pre_auth_session_id': _preAuthSessionId!,
      'device_id': _deviceId!,
      'otp': otp,
    };
    final res = await ApiClient.instance.post(
      '/api/v1/auth/user/otp-verify',
      body,
    );
    accessToken = res['access_token'] as String?;
    refreshToken = res['refresh_token'] as String?;
    expiresAt = DateTime.tryParse(res['expires_at']?.toString() ?? '');
    currentUser = res['user'] as Map<String, dynamic>?;
    await SecureTokenStore.instance.save(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
    );
  }

  /// Restores a persisted session from secure storage and eagerly validates it.
  /// Returns true only if a usable (live or refreshable) access token exists.
  /// This is the authoritative "is the user logged in?" check used at startup.
  Future<bool> restoreSession() async {
    final session = await SecureTokenStore.instance.read();
    accessToken = session.accessToken;
    refreshToken = session.refreshToken;
    expiresAt = session.expiresAt;

    if (accessToken == null || accessToken!.isEmpty) return false;

    // Eagerly validate / refresh so callers get a reliable answer.
    final token = await ensureAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<String?> ensureAccessToken() async {
    if (accessToken == null || accessToken!.isEmpty) {
      await restoreSession();
    }
    final now = DateTime.now().toUtc();
    if (accessToken != null &&
        accessToken!.isNotEmpty &&
        expiresAt != null &&
        expiresAt!.toUtc().isAfter(now.add(const Duration(minutes: 2)))) {
      return accessToken;
    }
    // No refresh token available — the session is dead. Clear it so the app
    // routes back to sign-in rather than retrying forever with an expired token.
    if (refreshToken == null || refreshToken!.isEmpty) {
      await clearSession();
      return null;
    }
    Map<String, dynamic> res;
    try {
      res = await ApiClient.instance.post('/api/v1/refresh', {
        'refresh_token': refreshToken,
      });
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await clearSession();
        return null;
      }
      rethrow;
    }
    accessToken = res['access_token'] as String?;
    refreshToken = res['refresh_token'] as String? ?? refreshToken;
    expiresAt = DateTime.tryParse(res['expires_at']?.toString() ?? '');
    await SecureTokenStore.instance.save(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
    );
    return accessToken;
  }

  Future<void> clearSession() async {
    accessToken = null;
    refreshToken = null;
    expiresAt = null;
    currentUser = null;
    await SecureTokenStore.instance.clear();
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
    if (useMockAuth) {
      currentUser ??= {
        'id': 'mock-user',
        'name': 'Mock User',
        'f_name': 'Mock',
        'l_name': 'User',
        'phone': '+919876543210',
        'email': 'mock.user@example.com',
      };
      return currentUser!;
    }

    final token = await ensureAccessToken();
    if (token == null) {
      throw const ApiException(401, 'Not authenticated');
    }
    final res = await ApiClient.instance.get(
      '/api/v1/profile',
      token: token,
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
    if (useMockAuth) {
      currentUser = {
        ...?currentUser,
        ...fields,
      };
      return;
    }

    if (accessToken == null) {
      throw const ApiException(401, 'Not authenticated');
    }
    await ApiClient.instance.put('/api/v1/profile', fields, token: accessToken);
  }
}
