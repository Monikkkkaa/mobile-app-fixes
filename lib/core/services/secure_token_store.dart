import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredSession {
  const StoredSession({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String? accessToken;
  final String? refreshToken;
  final DateTime? expiresAt;
}

class SecureTokenStore {
  SecureTokenStore._();
  static final instance = SecureTokenStore._();

  String? inMemoryToken;

  static const _storage = FlutterSecureStorage();
  static const _accessTokenKey = 'auth.access_token';
  static const _refreshTokenKey = 'auth.refresh_token';
  static const _expiresAtKey = 'auth.expires_at';

  Future<void> save({
    required String? accessToken,
    required String? refreshToken,
    required DateTime? expiresAt,
  }) async {
    if (accessToken != null && accessToken.isNotEmpty) {
      inMemoryToken = accessToken;
      await _storage.write(key: _accessTokenKey, value: accessToken);
    }
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    }
    if (expiresAt != null) {
      await _storage.write(
        key: _expiresAtKey,
        value: expiresAt.toUtc().toIso8601String(),
      );
    }
  }

  Future<StoredSession> read() async {
    final expiresAtRaw = await _storage.read(key: _expiresAtKey);
    final accessToken = await _storage.read(key: _accessTokenKey);
    inMemoryToken = accessToken;
    return StoredSession(
      accessToken: accessToken,
      refreshToken: await _storage.read(key: _refreshTokenKey),
      expiresAt: DateTime.tryParse(expiresAtRaw ?? ''),
    );
  }

  Future<void> clear() async {
    inMemoryToken = null;
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _expiresAtKey);
  }
}
