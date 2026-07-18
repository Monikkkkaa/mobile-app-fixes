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

  Future<bool> restoreSession() async {
    final session = await SecureTokenStore.instance.read();
    accessToken = session.accessToken;
    refreshToken = session.refreshToken;
    expiresAt = session.expiresAt;
    return accessToken != null && accessToken!.isNotEmpty;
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
    if (refreshToken == null || refreshToken!.isEmpty) {
      return accessToken;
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

  Future<List<Map<String, dynamic>>> getCarePlans() async {
    if (useMockAuth) {
      return [
        {
          'id': 'mock-care-plan',
          'title': 'Mock Wellness Plan',
          'status': 'active',
          'summary': 'A local demo care plan for checking the UI.',
        },
      ];
    }

    if (accessToken == null) {
      throw const ApiException(401, 'Not authenticated');
    }
    final res = await ApiClient.instance.get(
      '/api/v1/me/care-plans',
      token: accessToken,
    );
    final data = res['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> getCarePlan(String id) async {
    if (useMockAuth) {
      return {
        'id': id,
        'title': 'Mock Wellness Plan',
        'status': 'active',
        'summary': 'A local demo care plan for checking the UI.',
      };
    }

    if (accessToken == null) {
      throw const ApiException(401, 'Not authenticated');
    }
    final res = await ApiClient.instance.get(
      '/api/v1/me/care-plans/$id',
      token: accessToken,
    );
    final data = res['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ApiException(0, 'Invalid care plan response');
  }

  Future<List<Map<String, dynamic>>> getTodayCareActions() async {
    if (useMockAuth) {
      return [
        {
          'id': 'mock-action-1',
          'title': 'Morning vitals check',
          'status': 'pending',
          'time': '09:00',
        },
        {
          'id': 'mock-action-2',
          'title': 'Medication reminder',
          'status': 'pending',
          'time': '13:00',
        },
      ];
    }

    if (accessToken == null) {
      throw const ApiException(401, 'Not authenticated');
    }
    final res = await ApiClient.instance.get(
      '/api/v1/me/care-plan-actions/today',
      token: accessToken,
    );
    final data = res['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<void> logCareAction(
    String actionId, {
    String status = 'completed',
    String? note,
  }) async {
    if (useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return;
    }

    if (accessToken == null) {
      throw const ApiException(401, 'Not authenticated');
    }
    await ApiClient.instance.post(
      '/api/v1/me/care-plan-actions/$actionId/logs',
      {'status': status, if (note != null && note.isNotEmpty) 'note': note},
      token: accessToken,
    );
  }
}
